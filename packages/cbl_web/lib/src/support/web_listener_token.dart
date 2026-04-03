import 'dart:async';
import 'dart:js_interop';

import 'package:cbl/cbl.dart';
import 'package:cbl/src/support/listener_token.dart';

import '../bindings/cbl_js_base.dart';
import 'web_streams.dart';

/// Async listener token implementation for web platform.
///
/// Wraps a [StreamSubscription] and a cleanup function. When removed, the
/// subscription is cancelled and cleanup is called in one operation —
/// preventing the double-removal bug that occurs when onDone fires after
/// manual cancellation.
class WebListenerToken extends AsyncListenerToken {
  WebListenerToken._(this._subscription, this._cleanup);

  /// Creates a [WebListenerToken] from a subscription and a JS listener token.
  factory WebListenerToken.fromJSToken(
    StreamSubscription<void> subscription,
    JSChangeListenerToken jsToken,
  ) =>
      WebListenerToken._(subscription, jsToken.remove);

  /// Creates a [WebListenerToken] from a subscription and a cleanup callback.
  ///
  /// Use this for property-based JS callbacks (e.g., replicator
  /// `onStatusChange`) where there is no JS token to remove.
  factory WebListenerToken.fromCleanup(
    StreamSubscription<void> subscription,
    void Function() cleanup,
  ) =>
      WebListenerToken._(subscription, cleanup);

  final StreamSubscription<void> _subscription;
  final void Function() _cleanup;

  @override
  Future<void> removeListener() async {
    super.removeListener();
    _cleanup();
    await _subscription.cancel();
  }
}

/// Creates a [ListenerToken] that bridges a JS change listener to a Dart
/// callback.
///
/// This is the single place where JS `addChangeListener`-style listeners are
/// wired to Dart streams. For property-based callbacks (like replicator
/// `onStatusChange`), use [WebListenerToken.fromCleanup] directly.
///
/// [addJSListener] registers the JS callback and returns the JS token.
/// [onEvent] is called for each JS event to produce the Dart event.
/// [listener] is the Dart callback to invoke.
Future<ListenerToken> createWebListenerToken<TJSEvent extends JSAny?,
    TDartEvent>({
  required JSChangeListenerToken Function(JSFunction callback) addJSListener,
  required TDartEvent Function(TJSEvent event) onEvent,
  required void Function(TDartEvent) listener,
}) async {
  final controller = StreamController<TDartEvent>();

  final jsCallback = ((TJSEvent event) {
    if (!controller.isClosed) {
      controller.add(onEvent(event));
    }
  }).toJS;

  final jsToken = addJSListener(jsCallback);
  final subscription = controller.stream.listen(listener);

  return WebListenerToken._(subscription, jsToken.remove);
}

/// Creates an [AsyncListenStream] that bridges a JS change listener to a Dart
/// stream.
///
/// Same pattern as [createWebListenerToken] but returns a stream instead of
/// a token.
///
/// Cleanup (JS listener removal) is wired to [StreamController.onCancel] so
/// that cancelling a subscription reliably removes the underlying JS listener,
/// regardless of whether the stream is explicitly closed.
AsyncListenStream<TDartEvent>
    createWebListenStream<TJSEvent extends JSAny?, TDartEvent>({
  required JSChangeListenerToken Function(JSFunction callback) addJSListener,
  required TDartEvent Function(TJSEvent event) onEvent,
}) {
  // late allows the two closures (onCancel and jsCallback) to reference each
  // other's values before they are assigned.
  late final JSChangeListenerToken jsToken;
  late final StreamController<TDartEvent> controller;

  controller = StreamController<TDartEvent>(
    onCancel: () async {
      // Remove the JS listener as soon as the Dart subscriber cancels,
      // preventing a permanent leak of JS-side memory and callbacks.
      try {
        jsToken.remove();
      } on Object catch (_) {
        // Ignore — the JS side may already have cleaned up.
      }
      await controller.close();
    },
  );

  final jsCallback = ((TJSEvent event) {
    if (!controller.isClosed) {
      controller.add(onEvent(event));
    }
  }).toJS;

  jsToken = addJSListener(jsCallback);

  return SimpleAsyncListenStream(controller.stream, () async {});
}
