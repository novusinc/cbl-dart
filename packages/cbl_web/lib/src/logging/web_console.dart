import 'dart:js_interop';

/// JS console bindings for logging
@JS('console')
extension type JSConsole._(JSObject _) implements JSObject {
  external static JSConsole get console;
  
  external JSVoid log(JSString message);
  external JSVoid info(JSString message);
  external JSVoid warn(JSString message);
  external JSVoid error(JSString message);
  external JSVoid debug(JSString message);
}

/// Gets the browser console instance
JSConsole get console => JSConsole.console;
