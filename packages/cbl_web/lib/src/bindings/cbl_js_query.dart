import 'dart:js_interop';

import 'cbl_js_base.dart';

/// JS Query class binding.
///
/// CBL-JS v1.0 API:
/// - `execute()` returns Promise<Array<object>> (two overloads in TS)
/// - `explanation` is a property (not a method)
/// - `columnNames` provides result column names
/// - `parameters` is a get/set property
/// - `parameterNames` lists declared parameter names
/// - `interrupt()` cancels a running query
/// - `addChangeListener()` for live queries
/// - `registerUserFunction()` for custom N1QL functions
@JS()
extension type JSQuery._(JSObject _) implements JSObject {
  /// Executes the query — returns array of result objects.
  external JSPromise<JSArray<JSObject>> execute();

  /// Adds a change listener to the query.
  external JSChangeListenerToken addChangeListener(JSFunction callback);

  /// Removes a change listener.
  external JSVoid removeChangeListener(JSChangeListenerToken token);

  /// The query explanation (optimization info). Property, not method.
  external JSString? get explanation;

  /// Sets query parameters.
  external set parameters(JSObject? value);

  /// Gets query parameters.
  external JSObject? get parameters;

  /// The column names of the query results.
  external JSArray<JSString>? get columnNames;

  /// The declared parameter names.
  external JSArray<JSString>? get parameterNames;

  /// Interrupts a running query execution.
  external JSVoid interrupt();

  /// Registers a custom user function for use in N1QL queries.
  ///
  /// Web-only feature not available in native CBL.
  external static JSVoid registerUserFunction(
    JSString name,
    JSFunction implementation, [
    JSObject? options,
  ]);
}
