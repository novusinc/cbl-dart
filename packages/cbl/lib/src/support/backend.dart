import '../database/database.dart';
import '../database/database_configuration.dart';
import '../replication/configuration.dart';
import '../replication/replicator.dart';
import '../typed_data/adapter.dart';
import 'backend_default.dart'
    if (dart.library.js_interop) 'backend_web_stub.dart' as impl;

/// Backend interface for creating async databases.
///
/// Native platforms default to [WorkerDatabase]. Web registers its own
/// implementation via [CblBackend.asyncDatabase].
abstract interface class AsyncDatabaseBackend {
  Future<AsyncDatabase> open(
    String name, [
    DatabaseConfiguration? config,
    TypedDataAdapter? typedDataAdapter,
  ]);

  Future<void> remove(String name, {String? directory});
  Future<bool> exists(String name, {String? directory});
  Future<void> copy({
    required String from,
    required String name,
    DatabaseConfiguration? config,
  });
}

/// Backend interface for creating async replicators.
///
/// Native platforms default to [ProxyReplicator]. Web registers its own
/// implementation via [CblBackend.asyncReplicator].
abstract interface class AsyncReplicatorBackend {
  Future<AsyncReplicator> create(ReplicatorConfiguration config);
}

/// Registry for platform-specific async database and replicator backends.
///
/// On native platforms, this defaults to the standard WorkerDatabase and
/// ProxyReplicator implementations. On web, [CouchbaseLiteWeb.init()] from
/// the `cbl_web` package registers JS interop backends.
///
/// This enables platform-agnostic code to use [Database.openAsync] and
/// [Replicator.createAsync] without knowing the underlying backend.
class CblBackend {
  CblBackend._();

  static AsyncDatabaseBackend? _database;
  static AsyncReplicatorBackend? _replicator;

  /// The current async database backend.
  static AsyncDatabaseBackend get asyncDatabase =>
      _database ?? impl.defaultAsyncDatabaseBackend;

  /// Sets the async database backend.
  static set asyncDatabase(AsyncDatabaseBackend backend) =>
      _database = backend;

  /// The current async replicator backend.
  static AsyncReplicatorBackend get asyncReplicator =>
      _replicator ?? impl.defaultAsyncReplicatorBackend;

  /// Sets the async replicator backend.
  static set asyncReplicator(AsyncReplicatorBackend backend) =>
      _replicator = backend;
}
