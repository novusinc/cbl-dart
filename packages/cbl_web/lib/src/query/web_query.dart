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

  /// Sets parameters from a [Parameters] object.
  ///
  /// Since [Parameters] does not expose its keys, use [setParametersFromMap]
  /// to set parameters from a plain map for full fidelity.
  @override
  Future<void> setParameters(Parameters? value) async {
    _checkOpen();
    _parameters = value;
    // Parameters doesn't expose keys — if the caller needs full control,
    // they should use setParametersFromMap() instead.
    // Setting null clears all parameters.
    if (value == null) {
      _jsQuery.parameters = null;
    }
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
      // CBL-JS uses a property `explanation`, not a method `explain()`.
      return _jsQuery.explanation.toDart;
    } on Object catch (e) {
      throw convertJSError(e);
    }
  }

  @override
  Future<ListenerToken> addChangeListener(
    QueryChangeListener listener,
  ) async {
    _checkOpen();
    final controller = StreamController<QueryChange>();

    final jsCallback = ((JSAny event) {
      // Re-execute asynchronously and push results to the stream.
      execute().then(
        (resultSet) {
          if (!controller.isClosed) {
            controller.add(QueryChange(this, resultSet));
          }
        },
        onError: (Object e) {
          if (!controller.isClosed) {
            controller.addError(e);
          }
        },
      );
    }).toJS;

    final jsToken = _jsQuery.addChangeListener(jsCallback);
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
    final controller = StreamController<QueryChange>();

    final jsCallback = ((JSAny event) {
      execute().then(
        (resultSet) {
          if (!controller.isClosed) {
            controller.add(QueryChange(this, resultSet));
          }
        },
        onError: (Object e) {
          if (!controller.isClosed) {
            controller.addError(e);
          }
        },
      );
    }).toJS;

    final jsToken = _jsQuery.addChangeListener(jsCallback);

    return SimpleAsyncListenStream(
      controller.stream,
      () async {
        _jsQuery.removeChangeListener(jsToken);
        await controller.close();
      },
    );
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
  /// Web-only — not available in the [AsyncQuery] interface.
  List<String>? get parameterNames {
    final jsNames = _jsQuery.parameterNames;
    if (jsNames == null) {
      return null;
    }
    return jsNames.toDart.map((e) => e.toDart).toList();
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
      if (result == null) return null;
      return dartMapToJSObject({'value': result});
    }).toJS;

    final options = requiredArgs != null
        ? dartMapToJSObject({'requiredArgs': requiredArgs})
        : null;

    JSQuery.registerUserFunction(name.toJS, jsImpl, options);
  }
}
