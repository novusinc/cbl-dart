import 'dart:js_interop';

import 'cbl_js_base.dart';

/// JS Query class binding.
///
/// CBL-JS v1.0 API:
/// - `execute()` returns `Promise<T[]>`
/// - `explanation` is a non-nullable getter property
/// - `columnNames` is a readonly array
/// - `parameterNames` is a `Set<string>` (not an array)
/// - `parameters` is a get/set property
/// - `interrupt()` cancels a running query
/// - `addChangeListener()` for live queries; removal via `token.remove()`
/// - `registerUserFunction()` is an instance method (also exported top-level
///   as `RegisterUserFunction`)
@JS()
extension type JSQuery._(JSObject _) implements JSObject {
  /// Executes the query — returns array of result objects.
  external JSPromise<JSArray<JSObject>> execute();

  /// Adds a change listener to the query.
  external JSChangeListenerToken addChangeListener(JSFunction callback);

  /// The query explanation (optimization info). Non-nullable property.
  external JSString get explanation;

  /// Sets query parameters.
  external set parameters(JSObject? value);

  /// Gets query parameters.
  external JSObject? get parameters;

  /// The column names of the query results.
  external JSArray<JSString>? get columnNames;

  /// The declared parameter names as a JS `Set<string>`.
  /// Use `jsArrayFrom` to iterate — do NOT call `.toDart` directly.
  external JSObject? get parameterNames;

  /// Interrupts a running query execution.
  external void interrupt();
}

/// Top-level `RegisterUserFunction` export from @couchbase/lite-js.
///
/// This is a module-level function, not a method on Query.
/// CBL-JS: `RegisterUserFunction(name, implementation, options?): void`
@JS('RegisterUserFunction')
external void jsRegisterUserFunction(
  JSString name,
  JSFunction implementation, [
  JSObject? options,
]);
