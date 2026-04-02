import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show TypedDataAdapter;

import '../couchbase_lite_web.dart';
import '../support/platform_support.dart';

/// Web implementation of [AsyncDatabaseBackend].
///
/// Routes database operations to the Couchbase Lite JS API via JS interop.
/// Every operation awaits [ensureWebInitialized] before proceeding, so
/// callers do not need to call [CouchbaseLiteWeb.init] explicitly.
final class WebAsyncDatabaseBackend implements AsyncDatabaseBackend {
  @override
  Future<AsyncDatabase> open(
    String name, [
    DatabaseConfiguration? config,
    TypedDataAdapter? typedDataAdapter,
  ]) async {
    await ensureWebInitialized();
    // TODO: Implement WebDatabase.open via JS interop.
    throw UnimplementedError('WebDatabase.open is not yet implemented.');
  }

  @override
  Future<void> remove(String name, {String? directory}) async {
    await ensureWebInitialized();
    // TODO: Implement database removal via JS interop.
    throw UnimplementedError('WebDatabase.remove is not yet implemented.');
  }

  @override
  Future<bool> exists(String name, {String? directory}) async {
    await ensureWebInitialized();
    // TODO: Implement database existence check via JS interop.
    throw UnimplementedError('WebDatabase.exists is not yet implemented.');
  }

  @override
  Future<void> copy({
    required String from,
    required String name,
    DatabaseConfiguration? config,
  }) =>
      requireNative('Database.copy');
}
