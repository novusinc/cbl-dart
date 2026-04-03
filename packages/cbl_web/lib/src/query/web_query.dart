import 'dart:async';
import 'dart:js_interop';

import 'package:cbl/cbl.dart';

import '../bindings/cbl_js_bindings.dart';
import '../support/js_interop_utils.dart';
import '../support/web_errors.dart';
import '../support/web_listener_token.dart';
import '../support/web_streams.dart';
import 'web_result.dart';

/// Web implementation of [AsyncQuery] backed by a JS Query.
///
/// Also exposes web-only methods not in the [AsyncQuery] interface:
/// [columnNames], [parameterNames], [interrupt], [registerUserFunction].
final class WebQuery implements AsyncQuery {
  WebQuery(this._jsQuery, this._queryString);

  final JSQuery _jsQuery;
  final String _queryString;
  Parameters? _parameters;
  var _isClosed = false;
  var _executing = false;
  var _pendingReExecution = false;

  void _checkOpen() {
    if (_isClosed) {
      throw DatabaseException(
        'Query has been closed.',
        DatabaseErrorCode.notOpen,
      );
    }
  }

  @override
  Parameters? get parameters => _parameters;

  /// Not supported on web — use [setParametersFromMap] instead.
  ///
  /// [Parameters] does not expose its keys, so they cannot be bridged to JS.
  /// Calling this with a non-null value throws [UnsupportedError].
  @override
  Future<void> setParameters(Parameters? value) async {
    _checkOpen();
    if (value != null) {
      throw UnsupportedError(
        'setParameters() is not supported on web because Parameters does not '
        'expose its keys. Use setParametersFromMap() instead.',
      );
    }
    _parameters = null;
    _jsQuery.parameters = null;
  }

  /// Sets query parameters from a plain [Map].
  ///
  /// Web-only convenience — use this instead of [setParameters] when you need
  /// to pass parameter values directly, since [Parameters] doesn't expose
  /// its keys for iteration.
  Future<void> setParametersFromMap(Map<String, Object?> params) async {
    _checkOpen();
    _jsQuery.parameters = dartMapToJSObject(params);
  }

  @override
  Future<ResultSet> execute() async {
    _checkOpen();
    try {
      final jsResults = await _jsQuery.execute().toDartSafe();
      final results = <Result>[];
      for (final jsRow in jsResults.toDart) {
        final rowMap = jsObjectToDartMap(jsRow);
        final columnNames = rowMap.keys.toList();
        results.add(WebResult(rowMap, columnNames));
      }
      return WebResultSet(results);
    } on CouchbaseLiteException {
      rethrow;
    } on Object catch (e) {
      throw convertJSError(e);
    }
  }

  @override
  Future<String> explain() async {
    _checkOpen();
    try {
      // CBL-JS `explanation` is a non-nullable getter property.
      return _jsQuery.explanation.toDart;
    } on Object catch (e) {
      throw convertJSError(e);
    }
  }

  /// Creates a JS callback that serializes query re-execution.
  ///
  /// Rapid change events are coalesced — if an execution is in flight, the
  /// next change is queued and fires once the current execution completes.
  /// This prevents out-of-order results.
  JSFunction _createChangeCallback(StreamController<QueryChange> controller) =>
      ((JSAny event) {
        if (_executing) {
          _pendingReExecution = true;
          return;
        }
        _reExecuteAndEmit(controller);
      }).toJS;

  void _reExecuteAndEmit(StreamController<QueryChange> controller) {
    _executing = true;
    execute().then(
      (resultSet) {
        if (!controller.isClosed) {
          controller.add(QueryChange(this, resultSet));
        }
        _executing = false;
        if (_pendingReExecution) {
          _pendingReExecution = false;
          _reExecuteAndEmit(controller);
        }
      },
      onError: (Object e) {
        if (!controller.isClosed) {
          controller.addError(e);
        }
        _executing = false;
        // A pending re-execution must still fire even after an error so that
        // the live query stream doesn't stall permanently on transient failures.
        if (_pendingReExecution) {
          _pendingReExecution = false;
          _reExecuteAndEmit(controller);
        }
      },
    );
  }

  @override
  Future<ListenerToken> addChangeListener(
    QueryChangeListener listener,
  ) async {
    _checkOpen();
    final controller = StreamController<QueryChange>();
    final JSChangeListenerToken jsToken;
    try {
      jsToken = _jsQuery.addChangeListener(
        _createChangeCallback(controller),
      );
    } on Object {
      await controller.close();
      rethrow;
    }
    final subscription = controller.stream.listen(listener);
    return WebListenerToken.fromJSToken(subscription, jsToken);
  }

  @override
  Future<void> removeChangeListener(ListenerToken token) async {
    if (token is WebListenerToken) {
      await token.removeListener();
    }
  }

  @override
  AsyncListenStream<QueryChange> changes() {
    _checkOpen();
    // Use late to allow onCancel and jsToken to reference each other.
    late final JSChangeListenerToken jsToken;
    late final StreamController<QueryChange> controller;
    controller = StreamController<QueryChange>(
      onCancel: () async {
        // CBL-JS Query has no removeChangeListener — use token.remove().
        jsToken.remove();
        await controller.close();
      },
    );
    jsToken = _jsQuery.addChangeListener(
      _createChangeCallback(controller),
    );
    return SimpleAsyncListenStream(controller.stream, () async {});
  }

  @override
  String? get jsonRepresentation => null;

  @override
  String? get sqlRepresentation => _queryString;

  /// Closes this query, preventing further execution.
  Future<void> close() async {
    _isClosed = true;
  }

  @override
  bool get isClosed => _isClosed;

  // === Web-only methods =====================================================

  /// The column names of the query results.
  ///
  /// Web-only — not available in the [AsyncQuery] interface.
  List<String>? get columnNames {
    final jsNames = _jsQuery.columnNames;
    if (jsNames == null) {
      return null;
    }
    return jsNames.toDart.map((e) => e.toDart).toList();
  }

  /// The declared parameter names in this query.
  ///
  /// CBL-JS returns a `Set<string>` for parameter names, converted
  /// to a Dart list via `Array.from()`.
  /// Web-only — not available in the [AsyncQuery] interface.
  List<String>? get parameterNames {
    final jsSet = _jsQuery.parameterNames;
    if (jsSet == null) {
      return null;
    }
    // Convert JS Set to Dart List via Array.from().
    final arr = jsArrayFrom(jsSet);
    return arr.toDart
        .map((e) => (e as JSString).toDart)
        .toList();
  }

  /// Interrupts a running query execution.
  ///
  /// Web-only — not available in the [AsyncQuery] interface.
  void interrupt() {
    _checkOpen();
    _jsQuery.interrupt();
  }

  /// Registers a custom user function for use in N1QL queries.
  ///
  /// Web-only — not available in native CBL.
  static void registerUserFunction(
    String name,
    Object? Function(List<Object?> args) implementation, {
    int? requiredArgs,
  }) {
    final jsImpl = ((JSArray<JSAny?> jsArgs) {
      final args = jsArrayToDartList(jsArgs);
      final result = implementation(args);
      if (result == null) {
        return null;
      }
      return dartMapToJSObject({'value': result});
    }).toJS;

    final options = requiredArgs != null
        ? dartMapToJSObject({'requiredArgs': requiredArgs})
        : null;

    jsRegisterUserFunction(name.toJS, jsImpl, options);
  }
}
