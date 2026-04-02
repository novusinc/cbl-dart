import 'dart:js_interop';

/// JS console bindings for logging.
@JS()
extension type JSConsole._(JSObject _) implements JSObject {
  external JSVoid log(JSString message);
  external JSVoid info(JSString message);
  external JSVoid warn(JSString message);
  external JSVoid error(JSString message);
  external JSVoid debug(JSString message);
}

/// Gets the browser console instance.
@JS('console')
external JSConsole get console;
