import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show InternalReplicatorConfiguration;

import '../bindings/cbl_js_bindings.dart';
import '../document/web_document_helpers.dart';
import '../support/js_interop_utils.dart';
import '../support/web_errors.dart';
import '../support/web_listener_token.dart';
import '../support/web_streams.dart';

/// Web implementation of [AsyncReplicator] backed by a JS Replicator.
///
/// CBL-JS uses a different API shape than the native SDK:
/// - Config uses `url` (not `target`), `credentials` (not `authenticator`),
///   and nested `collections: { name: { push, pull, documentIDs } }`.
/// - `run()` starts replication (not `start()`).
/// - Listeners are property-based (`onStatusChange`, `onDocuments`).
final class WebReplicator implements AsyncReplicator {
  WebReplicator._(this._jsReplicator, this._config);

  final JSReplicator _jsReplicator;
  final ReplicatorConfiguration _config;
  var _isClosed = false;

  // Stream controllers for property-based callbacks.
  StreamController<ReplicatorChange>? _statusController;
  StreamController<DocumentReplication>? _docController;
  var _callbacksInstalled = false;

  /// Creates a [WebReplicator] from a [ReplicatorConfiguration].
  ///
  /// [jsDatabase] is the JS database reference from [WebDatabase.jsDatabase].
  static Future<WebReplicator> create(
    ReplicatorConfiguration config,
    JSDatabase jsDatabase,
  ) async {
    final jsConfig = _buildJSConfig(config, jsDatabase);
    final jsReplicator = JSReplicator(jsConfig);
    return WebReplicator._(jsReplicator, config);
  }

  void _checkOpen() {
    if (_isClosed) {
      throw DatabaseException(
        'Replicator has been closed.',
        DatabaseErrorCode.notOpen,
      );
    }
  }

  @override
  ReplicatorConfiguration get config => _config;

  @override
  Future<ReplicatorStatus> get status async {
    _checkOpen();
    try {
      return _convertStatus(_jsReplicator.status);
    } on Object catch (e) {
      throw convertJSError(e);
    }
  }

  /// Server certificate access is not available on web.
  @override
  Future<Certificate?> get serverCertificate =>
      throw UnsupportedError(
        'Server certificate access is not supported on web. '
        'The browser handles TLS certificate verification.',
      );

  @override
  Future<void> start({bool reset = false}) async {
    _checkOpen();
    if (reset) {
      throw UnsupportedError(
        'Replicator checkpoint reset is not supported on web. '
        'CBL-JS does not expose a reset mechanism on run().',
      );
    }
    _installCallbacks();
    await _jsReplicator.run().toDartSafe();
  }

  @override
  Future<void> stop() async {
    _checkOpen();
    await _jsReplicator.stop().toDartSafe();
  }

  // === Callback management ==================================================

  /// Installs property-based JS callbacks that feed our stream controllers.
  /// CBL-JS uses `onStatusChange` and `onDocuments` properties, not
  /// `addChangeListener()`.
  void _installCallbacks() {
    if (_callbacksInstalled) return;
    _callbacksInstalled = true;

    _jsReplicator.onStatusChange = ((JSReplicatorStatus jsStatus) {
      final status = _convertStatus(jsStatus);
      _statusController?.add(_WebReplicatorChange(this, status));
    }).toJS;

    _jsReplicator.onDocuments = ((JSAny event) {
      final replication = _convertDocumentReplicationEvent(event);
      _docController?.add(replication);
    }).toJS;
  }

  void _ensureStatusController() {
    _statusController ??= StreamController<ReplicatorChange>.broadcast();
  }

  void _ensureDocController() {
    _docController ??= StreamController<DocumentReplication>.broadcast();
  }

  // === Change listeners =====================================================

  @override
  Future<ListenerToken> addChangeListener(
    ReplicatorChangeListener listener,
  ) async {
    _checkOpen();
    _ensureStatusController();
    _installCallbacks();
    // ignore: cancel_subscriptions — ownership transferred to WebListenerToken.
    final subscription = _statusController!.stream.listen(listener);
    return WebListenerToken.fromCleanup(subscription, () {
      if (!_statusController!.hasListener) {
        _jsReplicator.onStatusChange = null;
      }
    });
  }

  @override
  Future<ListenerToken> addDocumentReplicationListener(
    DocumentReplicationListener listener,
  ) async {
    _checkOpen();
    _ensureDocController();
    _installCallbacks();
    // ignore: cancel_subscriptions — ownership transferred to WebListenerToken.
    final subscription = _docController!.stream.listen(listener);
    return WebListenerToken.fromCleanup(subscription, () {
      if (!_docController!.hasListener) {
        _jsReplicator.onDocuments = null;
      }
    });
  }

  @override
  Future<void> removeChangeListener(ListenerToken token) async {
    if (token is WebListenerToken) {
      await token.removeListener();
    }
  }

  @override
  AsyncListenStream<ReplicatorChange> changes() {
    _checkOpen();
    _ensureStatusController();
    _installCallbacks();
    return SimpleAsyncListenStream(
      _statusController!.stream,
      () async {
        _jsReplicator.onStatusChange = null;
      },
    );
  }

  @override
  AsyncListenStream<DocumentReplication> documentReplications() {
    _checkOpen();
    _ensureDocController();
    _installCallbacks();
    return SimpleAsyncListenStream(
      _docController!.stream,
      () async {
        _jsReplicator.onDocuments = null;
      },
    );
  }

  // === Document replication event conversion =================================

  DocumentReplication _convertDocumentReplicationEvent(JSAny event) {
    final isPush = _extractBool(event, 'isPush') ?? false;
    final jsDocs = _extractArray(event, 'documents');
    final documents = <ReplicatedDocument>[];

    if (jsDocs != null) {
      for (final jsDoc in jsDocs) {
        if (jsDoc != null && !jsDoc.isUndefined) {
          final docObj = jsDoc as JSObject;
          final id =
              _extractString(docObj, 'id') ??
              _extractString(docObj, 'docID') ??
              '';
          final scope =
              _extractString(docObj, 'scope') ?? Scope.defaultName;
          final collection =
              _extractString(docObj, 'collection') ?? Collection.defaultName;
          final deleted =
              _extractBool(jsDoc, 'deleted') ?? false;
          final lostAccess =
              _extractBool(jsDoc, 'lostAccess') ?? false;
          final errorVal = docObj.getProperty<JSAny?>('error'.toJS);
          CouchbaseLiteException? error;
          if (errorVal != null && !errorVal.isUndefined) {
            error = convertJSError(errorVal);
          }
          final flags = <DocumentFlag>{
            if (deleted) DocumentFlag.deleted,
            if (lostAccess) DocumentFlag.accessRemoved,
          };
          documents.add(_WebReplicatedDocument(
            id: id,
            scope: scope,
            collection: collection,
            flags: flags,
            error: error,
          ));
        }
      }
    }

    return _WebDocumentReplication(this, isPush, documents);
  }

  @override
  Future<Set<String>> pendingDocumentIdsInCollection(
    Collection collection,
  ) =>
      throw UnsupportedError(
        'pendingDocumentIdsInCollection() is not supported on web. '
        'CBL-JS does not implement getPendingDocumentIDs().',
      );

  @override
  Future<bool> isDocumentPendingInCollection(
    String documentId,
    Collection collection,
  ) =>
      throw UnsupportedError(
        'isDocumentPendingInCollection() is not supported on web. '
        'CBL-JS does not implement isDocumentPending().',
      );

  @override
  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    _jsReplicator.onStatusChange = null;
    _jsReplicator.onDocuments = null;
    await _statusController?.close();
    await _docController?.close();
    try {
      await _jsReplicator.stop().toDartSafe();
    } on Object catch (_) {
      // Best-effort stop on close.
    }
  }

  @override
  bool get isClosed => _isClosed;

  // === Configuration conversion =============================================

  /// Builds a CBL-JS ReplicatorConfig object.
  ///
  /// CBL-JS config shape:
  /// ```js
  /// {
  ///   database: jsDatabase,
  ///   url: 'wss://...',
  ///   credentials: { username: '...', password: '...' },
  ///   collections: {
  ///     'collectionName': {
  ///       push: { continuous: true, filter: fn },
  ///       pull: { continuous: true, channels: [...],
  ///               conflictResolver: fn, filter: fn,
  ///               enableAutoPurge: true },
  ///       documentIDs: [...],
  ///       resetCheckpoint: false,
  ///     }
  ///   }
  /// }
  /// ```
  static JSObject _buildJSConfig(
    ReplicatorConfiguration config,
    JSDatabase jsDatabase,
  ) {
    final jsConfigMap = <String, Object?>{
      'database': jsDatabase,
    };

    // Target endpoint — CBL-JS uses 'url' not 'target'.
    final target = config.target;
    if (target is UrlEndpoint) {
      jsConfigMap['url'] = target.url.toString();
    } else {
      throw UnsupportedError(
        'Only UrlEndpoint is supported on web. '
        'DatabaseEndpoint and MessageEndpoint are not available.',
      );
    }

    // Credentials — CBL-JS uses { username, password } not an authenticator
    // class.
    final auth = config.authenticator;
    if (auth is BasicAuthenticator) {
      jsConfigMap['credentials'] = {
        'username': auth.username,
        'password': auth.password,
      };
    } else if (auth is SessionAuthenticator) {
      // Session auth doesn't map directly to CBL-JS credentials.
      // Pass as headers instead.
      final headers = Map<String, String>.from(config.headers ?? {});
      final cookieName = auth.cookieName;
      headers['Cookie'] = '$cookieName=${auth.sessionId}';
      jsConfigMap['headers'] = headers;
    }

    if (config.headers != null && !jsConfigMap.containsKey('headers')) {
      jsConfigMap['headers'] = config.headers;
    }

    // Per-collection configuration — CBL-JS uses nested objects.
    final jsCollections = <String, Object?>{};

    for (final entry in config.collections.entries) {
      final col = entry.key;
      final colConfig = entry.value;

      final pushConfig = <String, Object?>{
        'continuous': config.continuous,
      };
      final pullConfig = <String, Object?>{
        'continuous': config.continuous,
      };

      if (colConfig.channels case final ch? when ch.isNotEmpty) {
        pullConfig['channels'] = ch;
      }

      if (colConfig.pushFilter != null) {
        pushConfig['filter'] =
            ((JSAny jsDoc, JSNumber flags) {
              final doc = jsDocumentToDart(jsDoc as JSDocument);
              final docFlags = _jsDocFlagsToSet(flags.toDartInt);
              final result = colConfig.pushFilter!(doc, docFlags);
              if (result is bool) {
                return result.toJS;
              }
              return true.toJS;
            }).toJS;
      }

      if (colConfig.pullFilter != null) {
        pullConfig['filter'] =
            ((JSAny jsDoc, JSNumber flags) {
              final doc = jsDocumentToDart(jsDoc as JSDocument);
              final docFlags = _jsDocFlagsToSet(flags.toDartInt);
              final result = colConfig.pullFilter!(doc, docFlags);
              if (result is bool) {
                return result.toJS;
              }
              return true.toJS;
            }).toJS;
      }

      if (colConfig.conflictResolver != null) {
        pullConfig['conflictResolver'] =
            ((JSAny mine, JSAny? theirs) {
              final local = jsDocumentToDart(mine as JSDocument);
              final remote = theirs != null && !theirs.isUndefined
                  ? jsDocumentToDart(theirs as JSDocument)
                  : null;
              final docId = local.id;
              final result = colConfig.conflictResolver!.resolve(
                _WebConflict(docId, local, remote),
              );
              if (result is Document) {
                return documentToJS(result);
              }
              return null;
            }).toJS;
      }

      final colConfigMap = <String, Object?>{
        'push': pushConfig,
        'pull': pullConfig,
      };

      if (colConfig.documentIds case final ids? when ids.isNotEmpty) {
        colConfigMap['documentIDs'] = ids;
      }

      jsCollections[col.name] = colConfigMap;
    }

    if (jsCollections.isNotEmpty) {
      jsConfigMap['collections'] = jsCollections;
    }

    return dartMapToJSObject(jsConfigMap);
  }

  static ReplicatorStatus _convertStatus(JSReplicatorStatus jsStatus) {
    final activityStr = jsStatus.status?.toDart ?? JSReplicatorActivity.stopped;
    final activity = switch (activityStr) {
      JSReplicatorActivity.stopped => ReplicatorActivityLevel.stopped,
      JSReplicatorActivity.offline => ReplicatorActivityLevel.offline,
      JSReplicatorActivity.connecting => ReplicatorActivityLevel.connecting,
      JSReplicatorActivity.idle => ReplicatorActivityLevel.idle,
      JSReplicatorActivity.busy => ReplicatorActivityLevel.busy,
      _ => ReplicatorActivityLevel.stopped,
    };

    // CBL-JS exposes pushed/pulled revision counts but not a total.
    // Progress is reported as the count of completed revisions; the
    // progress fraction is always 0.0 or 1.0 since we lack a total.
    final pushed = jsStatus.pushedRevisions?.toDartInt ?? 0;
    final pulled = jsStatus.pulledRevisions?.toDartInt ?? 0;
    final completed = pushed + pulled;
    final progress = ReplicatorProgress(completed, completed > 0 ? 1.0 : 0.0);

    CouchbaseLiteException? error;
    final jsError = jsStatus.error;
    if (jsError != null && !jsError.isUndefined) {
      error = convertJSError(jsError);
    }

    return ReplicatorStatus(activity, progress, error);
  }
}

// === Helpers ================================================================

bool? _extractBool(JSAny value, String key) {
  final prop = (value as JSObject).getProperty<JSAny?>(key.toJS);
  if (prop != null && prop.typeofEquals('boolean')) {
    return (prop as JSBoolean).toDart;
  }
  return null;
}

/// Extracts a string property from a JS object, guarding with [typeofEquals]
/// before casting so a non-string value cannot produce a garbage result.
String? _extractString(JSAny value, String key) {
  final prop = (value as JSObject).getProperty<JSAny?>(key.toJS);
  if (prop != null && prop.typeofEquals('string')) {
    return (prop as JSString).toDart;
  }
  return null;
}

List<JSAny?>? _extractArray(JSAny value, String key) {
  final prop = (value as JSObject).getProperty<JSAny?>(key.toJS);
  if (prop != null && !prop.isUndefined) {
    return (prop as JSArray<JSAny?>).toDart;
  }
  return null;
}

/// Converts CBL-JS DocumentFlags integer to a Set<DocumentFlag>.
/// CBL-JS: none=0, deleted=1, accessRemoved=2.
Set<DocumentFlag> _jsDocFlagsToSet(int flags) {
  final result = <DocumentFlag>{};
  if (flags & 1 != 0) {
    result.add(DocumentFlag.deleted);
  }
  if (flags & 2 != 0) {
    result.add(DocumentFlag.accessRemoved);
  }
  return result;
}

// === Internal types =========================================================

final class _WebReplicatorChange implements ReplicatorChange {
  _WebReplicatorChange(this.replicator, this.status);

  @override
  final Replicator replicator;

  @override
  final ReplicatorStatus status;
}

final class _WebDocumentReplication implements DocumentReplication {
  _WebDocumentReplication(this.replicator, this.isPush, this.documents);

  @override
  final Replicator replicator;

  @override
  final bool isPush;

  @override
  final List<ReplicatedDocument> documents;
}

final class _WebReplicatedDocument implements ReplicatedDocument {
  _WebReplicatedDocument({
    required this.id,
    required this.scope,
    required this.collection,
    required this.flags,
    this.error,
  });

  @override
  final String id;

  @override
  final String scope;

  @override
  final String collection;

  @override
  final Set<DocumentFlag> flags;

  @override
  final Object? error;
}

final class _WebConflict implements Conflict {
  _WebConflict(this.documentId, this.localDocument, this.remoteDocument);

  @override
  final String documentId;

  @override
  final Document? localDocument;

  @override
  final Document? remoteDocument;
}
