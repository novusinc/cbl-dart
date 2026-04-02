import 'dart:js_interop';

import 'package:cbl/cbl.dart';

import 'web_console.dart';

/// A [Logger] implementation that forwards log messages to the browser console.
///
/// This logger uses the browser's native console methods (console.log,
/// console.info, console.warn, console.error, console.debug) based on the
/// log level.
final class WebLogger extends Logger {
  /// Creates a new [WebLogger] with the given minimum [level].
  WebLogger([super.level]);

  @override
  void log(LogLevel level, LogDomain domain, String message) {
    final formattedMessage = '[CBL:${domain.name}] $message';

    switch (level) {
      case LogLevel.debug:
        console.debug(formattedMessage.toJS);
      case LogLevel.verbose:
        console.log(formattedMessage.toJS);
      case LogLevel.info:
        console.info(formattedMessage.toJS);
      case LogLevel.warning:
        console.warn(formattedMessage.toJS);
      case LogLevel.error:
        console.error(formattedMessage.toJS);
      case LogLevel.none:
        // Don't log anything
        break;
    }
  }
}
