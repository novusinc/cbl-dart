import 'dart:js_interop';

/// JS Replicator class binding.
///
/// CBL-JS v1.0 API:
/// - Constructor takes a config object (not a class)
/// - `run()` starts replication (not `start()`)
/// - `stop()` stops replication
/// - `status` getter returns current status
/// - `onStatusChange` / `onDocuments` are property-based callbacks
@JS('Replicator')
extension type JSReplicator._(JSObject _) implements JSObject {
  external factory JSReplicator(JSObject config);

  /// Starts replication. CBL-JS uses `run()`, not `start()`.
  external JSPromise run();

  /// Stops replication. CBL-JS `stop()` is synchronous — not a Promise.
  external void stop();

  /// Gets the replicator status.
  external JSReplicatorStatus get status;

  /// Property-based status change callback.
  /// Set to a JS function that receives a status object.
  external set onStatusChange(JSFunction? callback);

  /// Property-based document replication callback.
  /// CBL-JS: `(collection, direction: 'push'|'pull', docs) => void`
  /// Each doc has `{ docID, deleted?, lostAccess?, error? }`.
  external set onDocuments(JSFunction? callback);
}

/// JS Replicator status.
///
/// CBL-JS returns: `{ status?: string, error?: object,
///   pushedRevisions?: number, pulledRevisions?: number }`
@JS()
extension type JSReplicatorStatus._(JSObject _) implements JSObject {
  /// Activity status: "connecting" | "busy" | "idle" | "stopped"
  external JSString? get status;

  /// Error object, if any.
  external JSAny? get error;

  /// Number of pushed revisions.
  external JSNumber? get pushedRevisions;

  /// Number of pulled revisions.
  external JSNumber? get pulledRevisions;
}

/// Replicator activity string constants (CBL-JS uses lowercase strings).
abstract final class JSReplicatorActivity {
  static const stopped = 'stopped';
  static const offline = 'offline';
  static const connecting = 'connecting';
  static const idle = 'idle';
  static const busy = 'busy';
}

/// JS Basic authenticator — used in `credentials` config field.
@JS()
extension type JSCredentials._(JSObject _) implements JSObject {
  external factory JSCredentials({
    JSString username,
    JSString password,
  });
}

/// JS Session authenticator.
@JS()
extension type JSSessionAuthenticator._(JSObject _) implements JSObject {
  external factory JSSessionAuthenticator({
    JSString sessionID,
    JSString? cookieName,
  });
}
