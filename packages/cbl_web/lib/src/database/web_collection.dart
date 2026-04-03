import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show DocumentFragmentImpl;

import '../bindings/cbl_js_bindings.dart';
import '../document/web_document_helpers.dart';
import '../support/js_interop_utils.dart';
import '../support/web_errors.dart';
import '../support/web_listener_token.dart';
import 'web_database.dart';
import 'web_scope.dart';

/// Web implementation of [AsyncCollection] backed by a JS Collection.
final class WebCollection implements AsyncCollection {
  WebCollection(this._jsCollection, this._name, this._scope, this._database);

  final JSCollection _jsCollection;
  final String _name;
  final WebScope _scope;
  final WebDatabase _database;

  @override
  String get name => _name;

  @override
  AsyncScope get scope => _scope;

  /// The [WebDatabase] that owns this collection.
  ///
  /// Web-only — used by the replicator backend to look up the correct
  /// database in [WebDatabaseRegistry].
  WebDatabase get database => _database;

  /// Returns [_jsCollection] after verifying the parent database is still open.
  ///
  /// All JS calls go through this getter so the closed-database check is
  /// enforced at a single point rather than repeated in every method.
  JSCollection get _col {
    if (_database.isClosed) {
      throw DatabaseException(
        'The database for collection "$_name" has been closed.',
        DatabaseErrorCode.notOpen,
      );
    }
    return _jsCollection;
  }

  @override
  Future<int> get count async {
    final jsCount = await _col.count().toDartSafe();
    return jsCount.toDartInt;
  }

  // === Document retrieval ===================================================

  @override
  Future<Document?> document(String id) async {
    try {
      final jsDoc = await _col.getDocument(id.toJS).toDartSafe();
      if (jsDoc == null) return null;
      return jsDocumentToDart(jsDoc);
    } on DatabaseException catch (e) {
      if (e.code == DatabaseErrorCode.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<DocumentFragment> operator [](String id) async {
    final doc = await document(id);
    return DocumentFragmentImpl(doc);
  }

  @override
  Future<D?> typedDocument<D extends TypedDocumentObject>(String id) =>
      throw UnsupportedError('Typed documents are not supported on web.');

  // === Document save ========================================================

  /// Saves a document to the collection.
  ///
  /// **Web limitation:** Only [ConcurrencyControl.lastWriteWins] is supported.
  /// CBL-JS does not expose a native `failOnConflict` mechanism — conflict
  /// detection is only available via [saveDocumentWithConflictHandler].
  @override
  Future<void> saveDocument(
    MutableDocument document, [
    ConcurrencyControl concurrencyControl = ConcurrencyControl.lastWriteWins,
  ]) async {
    if (concurrencyControl == ConcurrencyControl.failOnConflict) {
      throw UnsupportedError(
        'ConcurrencyControl.failOnConflict is not supported on web. '
        'CBL-JS does not expose a failOnConflict option for save(). '
        'Use saveDocumentWithConflictHandler() instead.',
      );
    }
    final jsDoc = documentToJS(document);
    await _col.save(jsDoc).toDartSafe();
  }

  /// Saves a document with a conflict handler.
  ///
  /// **Web difference:** The native `cbl` handler receives the document and
  /// can modify it in-place before returning `true` to retry. CBL-JS handlers
  /// instead return a strategy string (`'replace'`/`'revert'`/`'fail'`).
  /// We translate `true` → `'replace'` and `false` → `'revert'`.
  /// In-place document modifications by the handler are **not** persisted
  /// on web — only the original document or the conflicting version is kept.
  @override
  Future<bool> saveDocumentWithConflictHandler(
    MutableDocument document,
    SaveConflictHandler conflictHandler,
  ) async {
    final jsDoc = documentToJS(document);

    // CBL-JS ConflictHandler must return 'replace'|'revert'|'fail' — a string,
    // not a document object.
    final jsHandler =
        ((JSObject mine, JSObject? theirs) {
          final dartMine = jsDocumentToMutable(mine as JSDocument);
          final dartTheirs =
              theirs != null && !(theirs as JSAny).isUndefined
                  ? jsDocumentToDart(theirs as JSDocument)
                  : null;
          final result = conflictHandler(dartMine, dartTheirs);
          if (result is bool) {
            return (result ? 'replace' : 'revert').toJS;
          }
          // FutureOr<bool> that isn't bool must be Future<bool>.
          // CBL-JS conflict handlers must be synchronous.
          throw UnsupportedError(
            'Async conflict handlers are not supported on web. '
            'Return a bool synchronously from SaveConflictHandler.',
          );
        }).toJS;

    try {
      await _col.save(jsDoc, jsHandler).toDartSafe();
      return true;
    } on DatabaseException catch (e) {
      if (e.code == DatabaseErrorCode.conflict) {
        return false;
      }
      rethrow;
    }
  }

  @override
  AsyncSaveTypedDocument<D, MD> saveTypedDocument<
    D extends TypedDocumentObject,
    MD extends TypedMutableDocumentObject
  >(TypedMutableDocumentObject<D, MD> document) =>
      throw UnsupportedError('Typed documents are not supported on web.');

  // === Document delete/purge ================================================

  /// Deletes a document from the collection.
  ///
  /// **Web limitation:** Only [ConcurrencyControl.lastWriteWins] is supported.
  /// CBL-JS does not expose conflict control for delete operations.
  /// The native `cbl` package also has no `deleteDocumentWithConflictHandler`.
  @override
  Future<void> deleteDocument(
    Document document, [
    ConcurrencyControl concurrencyControl = ConcurrencyControl.lastWriteWins,
  ]) async {
    if (concurrencyControl == ConcurrencyControl.failOnConflict) {
      throw UnsupportedError(
        'ConcurrencyControl.failOnConflict is not supported on web. '
        'CBL-JS does not expose a failOnConflict option for delete().',
      );
    }
    final jsDoc = documentToJS(document);
    await _col.delete(jsDoc).toDartSafe();
  }

  @override
  Future<void> deleteTypedDocument(
    TypedDocumentObject document, [
    ConcurrencyControl concurrencyControl = ConcurrencyControl.lastWriteWins,
  ]) =>
      throw UnsupportedError('Typed documents are not supported on web.');

  @override
  Future<void> purgeDocument(Document document) =>
      purgeDocumentById(document.id);

  @override
  Future<void> purgeTypedDocument(TypedDocumentObject document) =>
      throw UnsupportedError('Typed documents are not supported on web.');

  @override
  Future<void> purgeDocumentById(String id) async {
    // CBL-JS DocID is a branded string — plain string at runtime.
    await _col.purge(id.toJS).toDartSafe();
  }

  // === Document expiration ==================================================

  @override
  Future<void> setDocumentExpiration(String id, DateTime? expiration) async {
    final jsDoc = await _col.getDocument(id.toJS).toDartSafe();
    if (jsDoc == null) {
      throw DatabaseException(
        'Document not found: $id',
        DatabaseErrorCode.notFound,
      );
    }
    final jsExpiration = expiration?.millisecondsSinceEpoch.toJS;
    await _col.setDocumentExpiration(jsDoc, jsExpiration).toDartSafe();
  }

  @override
  Future<DateTime?> getDocumentExpiration(String id) async {
    final jsDoc = await _col.getDocument(id.toJS).toDartSafe();
    if (jsDoc == null) {
      return null;
    }
    final result = await _col.getDocumentExpiration(jsDoc).toDartSafe();
    if (result == null) {
      return null;
    }
    if (result.typeofEquals('number')) {
      return DateTime.fromMillisecondsSinceEpoch(
        (result as JSNumber).toDartInt,
      );
    }
    return null;
  }

  // === Index management =====================================================

  @override
  Future<List<String>> get indexes {
    throw UnsupportedError(
      'Index enumeration is not supported on web. '
      'CBL-JS does not expose a runtime index listing API.',
    );
  }

  @override
  Future<QueryIndex?> index(String name) => throw UnsupportedError(
    'Index lookup is not supported on web. '
    'CBL-JS does not expose a runtime index API.',
  );

  @override
  Future<void> createIndex(String name, Index index) async {
    // CBL-JS requires indexes to be declared at database open time.
    throw UnsupportedError(
      'Creating indexes at runtime is not supported on web. '
      'Declare indexes in the collections config when opening the database.',
    );
  }

  @override
  Future<void> deleteIndex(String name) {
    throw UnsupportedError(
      'Runtime index deletion is not supported on web. '
      'Indexes are declared at database open time via WebDatabase.open().',
    );
  }

  // === Change listeners =====================================================

  /// CBL-JS CollectionChangeCallback receives a `Map<DocID, DocumentChange>`
  /// (a native JS Map), not a plain object. We extract doc IDs from the keys.
  CollectionChange _convertCollectionEvent(JSObject jsMap) {
    final keysIter = jsMap.callMethod<JSAny>('keys'.toJS);
    final keysArray = jsArrayFrom(keysIter);
    final docIds =
        keysArray.toDart.map((k) => (k as JSString).toDart).toList();
    return CollectionChange(this, docIds);
  }

  DocumentChange _convertDocumentEvent(JSDocumentChangeEvent event) =>
      DocumentChange(_database, this, event.id.toDart);

  @override
  Future<ListenerToken> addChangeListener(
    CollectionChangeListener listener,
  ) =>
      createWebListenerToken<JSObject, CollectionChange>(
        addJSListener: _col.addChangeListener,
        onEvent: _convertCollectionEvent,
        listener: listener,
      );

  @override
  Future<ListenerToken> addDocumentChangeListener(
    String id,
    DocumentChangeListener listener,
  ) =>
      createWebListenerToken<JSDocumentChangeEvent, DocumentChange>(
        // CBL-JS DocID is a branded string — plain string at runtime.
        addJSListener: (cb) =>
            _col.addDocumentChangeListener(id.toJS, cb),
        onEvent: _convertDocumentEvent,
        listener: listener,
      );

  @override
  Future<void> removeChangeListener(ListenerToken token) async {
    if (token is WebListenerToken) {
      await token.removeListener();
    }
  }

  @override
  AsyncListenStream<CollectionChange> changes() =>
      createWebListenStream<JSObject, CollectionChange>(
        addJSListener: _col.addChangeListener,
        onEvent: _convertCollectionEvent,
      );

  @override
  AsyncListenStream<DocumentChange> documentChanges(String id) =>
      createWebListenStream<JSDocumentChangeEvent, DocumentChange>(
        // CBL-JS DocID is a branded string — plain string at runtime.
        addJSListener: (cb) =>
            _col.addDocumentChangeListener(id.toJS, cb),
        onEvent: _convertDocumentEvent,
      );

  // === Web-only methods =====================================================

  /// Purges multiple documents by ID in a single batch.
  ///
  /// Web-only — not available in the [AsyncCollection] interface.
  Future<void> purgeMultiple(List<String> ids) async {
    final jsIds = ids.map((id) => id.toJS).toList().toJS;
    await _col.purgeMultiple(jsIds).toDartSafe();
  }

  /// Returns all document IDs in this collection.
  ///
  /// Web-only — not available in the [AsyncCollection] interface.
  Future<List<String>> documentIDs() async {
    final jsIds = await _col.documentIDs().toDartSafe();
    return jsIds.toDart.map((e) => e.toDart).toList();
  }

  /// Returns IDs of deleted documents in this collection.
  ///
  /// Web-only — not available in the [AsyncCollection] interface.
  Future<List<String>> deletedDocumentIDs() async {
    final jsIds = await _col.deletedDocumentIDs().toDartSafe();
    return jsIds.toDart.map((e) => e.toDart).toList();
  }

  /// Iterates over each document in this collection, calling [callback]
  /// for each one.
  ///
  /// Web-only — not available in the [AsyncCollection] interface.
  Future<void> eachDocument(
    void Function(Document document) callback,
  ) async {
    final jsCallback = ((JSDocument jsDoc) {
      callback(jsDocumentToDart(jsDoc));
    }).toJS;
    await _col.eachDocument(jsCallback).toDartSafe();
  }
}
