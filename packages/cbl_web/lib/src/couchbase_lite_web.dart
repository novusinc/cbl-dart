import 'package:cbl/cbl.dart';

import 'bindings/web_bindings.dart';
import 'database/web_async_database_backend.dart';
import 'platform/web_platform.dart';
import 'replication/web_async_replicator_backend.dart';

// The single initialization Future for the lifetime of the app.
// Set on the first call to CouchbaseLiteWeb.init() (or ensureWebInitialized).
// Subsequent calls return this same Future — awaiting a completed Future
// is a no-op in Dart.
Future<void>? _initFuture;

/// Returns the initialization [Future], starting initialization if it has
/// not already begun.
///
/// Called internally by [WebAsyncDatabaseBackend] and
/// [WebAsyncReplicatorBackend] before any JS operation. Safe to call
/// concurrently or multiple times — all callers await the same [Future].
Future<void> ensureWebInitialized() =>
    _initFuture ??= CouchbaseLiteWeb._doInit();

/// Initializes Couchbase Lite for web platforms.
///
/// On Flutter web, initialization begins automatically via
/// [CblWebPlugin.registerWith] before user code runs — explicit calls to
/// [init] are not required. The web backends ([WebAsyncDatabaseBackend],
/// [WebAsyncReplicatorBackend]) always await initialization before proceeding,
/// so [Database.openAsync] is safe to call without an explicit [init].
///
/// Call [init] explicitly only when you need to surface initialization errors
/// (e.g., missing WASM file) before the first database operation, or when not
/// using Flutter.
abstract final class CouchbaseLiteWeb {
  /// Starts initialization and returns the [Future] that completes when done.
  ///
  /// Idempotent — safe to call multiple times. Additional calls return the
  /// same [Future] as the first call.
  static Future<void> init() => ensureWebInitialized();

  static Future<void> _doInit() async {
    // 1. Detect and load JS library (CE or EE).
    final platform = WebPlatform.detect();
    await platform.initialize();

    // 2. Initialize bindings singleton.
    WebBindings.init(platform);

    // 3. Register web backends with cbl's registry.
    CblBackend.asyncDatabase = WebAsyncDatabaseBackend();
    CblBackend.asyncReplicator = WebAsyncReplicatorBackend();
  }
}
