import '../database/database.dart';
import '../database/database_configuration.dart';
import '../replication/configuration.dart';
import '../replication/replicator.dart';
import '../typed_data/adapter.dart';
import 'backend.dart';

/// Web stubs — throws until a web backend is registered via
/// [CblBackend.asyncDatabase] and [CblBackend.asyncReplicator].
final AsyncDatabaseBackend defaultAsyncDatabaseBackend =
    _WebStubDatabaseBackend();

final AsyncReplicatorBackend defaultAsyncReplicatorBackend =
    _WebStubReplicatorBackend();

Never _notInitialized() => throw UnsupportedError(
  'Couchbase Lite Web is not initialized. '
  'Call CouchbaseLiteWeb.init() before using the database API on web.',
);

final class _WebStubDatabaseBackend implements AsyncDatabaseBackend {
  @override
  Future<AsyncDatabase> open(
    String name, [
    DatabaseConfiguration? config,
    TypedDataAdapter? typedDataAdapter,
  ]) => _notInitialized();

  @override
  Future<void> remove(String name, {String? directory}) => _notInitialized();

  @override
  Future<bool> exists(String name, {String? directory}) => _notInitialized();

  @override
  Future<void> copy({
    required String from,
    required String name,
    DatabaseConfiguration? config,
  }) => _notInitialized();
}

final class _WebStubReplicatorBackend implements AsyncReplicatorBackend {
  @override
  Future<AsyncReplicator> create(ReplicatorConfiguration config) =>
      _notInitialized();
}
