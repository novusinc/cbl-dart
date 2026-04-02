import '../database/database.dart';
import '../database/database_configuration.dart';
import '../database/proxy_database.dart';
import '../replication/configuration.dart';
import '../replication/proxy_replicator.dart';
import '../replication/replicator.dart';
import '../typed_data/adapter.dart';
import 'backend.dart';

/// Default native async database backend using [WorkerDatabase].
final AsyncDatabaseBackend defaultAsyncDatabaseBackend =
    _NativeAsyncDatabaseBackend();

/// Default native async replicator backend using [ProxyReplicator].
final AsyncReplicatorBackend defaultAsyncReplicatorBackend =
    _NativeAsyncReplicatorBackend();

final class _NativeAsyncDatabaseBackend implements AsyncDatabaseBackend {
  @override
  Future<AsyncDatabase> open(
    String name, [
    DatabaseConfiguration? config,
    TypedDataAdapter? typedDataAdapter,
  ]) => WorkerDatabase.open(name, config, typedDataAdapter);

  @override
  Future<void> remove(String name, {String? directory}) =>
      WorkerDatabase.remove(name, directory: directory);

  @override
  Future<bool> exists(String name, {String? directory}) =>
      WorkerDatabase.exists(name, directory: directory);

  @override
  Future<void> copy({
    required String from,
    required String name,
    DatabaseConfiguration? config,
  }) => WorkerDatabase.copy(from: from, name: name, config: config);
}

final class _NativeAsyncReplicatorBackend implements AsyncReplicatorBackend {
  @override
  Future<AsyncReplicator> create(ReplicatorConfiguration config) =>
      ProxyReplicator.create(config);
}
