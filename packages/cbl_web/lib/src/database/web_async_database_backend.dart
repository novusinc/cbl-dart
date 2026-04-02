import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show TypedDataAdapter;

import '../couchbase_lite_web.dart';
import '../support/platform_support.dart';
import 'web_database.dart';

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
    return WebDatabase.open(name, config);
  }

  @override
  Future<void> remove(String name, {String? directory}) async {
    await ensureWebInitialized();
    return WebDatabase.remove(name, directory: directory);
  }

  @override
  Future<bool> exists(String name, {String? directory}) async {
    await ensureWebInitialized();
    return WebDatabase.exists(name, directory: directory);
  }

  @override
  Future<void> copy({
    required String from,
    required String name,
    DatabaseConfiguration? config,
  }) =>
      requireNative('Database.copy');
}
