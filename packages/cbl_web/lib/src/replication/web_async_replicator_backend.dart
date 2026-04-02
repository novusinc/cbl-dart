import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show InternalReplicatorConfiguration;

import '../couchbase_lite_web.dart';
import '../database/web_collection.dart';
import '../database/web_database.dart';
import 'web_replicator.dart';

/// Web implementation of [AsyncReplicatorBackend].
///
/// Routes replicator operations to the Couchbase Lite JS API via JS interop.
/// Awaits [ensureWebInitialized] before proceeding.
final class WebAsyncReplicatorBackend implements AsyncReplicatorBackend {
  @override
  Future<AsyncReplicator> create(ReplicatorConfiguration config) async {
    await ensureWebInitialized();

    // Look up the database that owns the collections being replicated.
    // WebCollection exposes its parent WebDatabase, so we can find the exact
    // database by name rather than picking an arbitrary open one.
    // .collections is from InternalReplicatorConfiguration extension.
    final firstCol = config.collections.keys.firstOrNull;
    final dbName =
        firstCol is WebCollection ? firstCol.database.name : null;
    final webDb = dbName != null
        ? WebDatabaseRegistry.byName(dbName)
        : WebDatabaseRegistry.any;

    if (webDb == null) {
      throw StateError(
        'No WebDatabase is currently open. '
        'Open a database before creating a replicator.',
      );
    }

    return WebReplicator.create(config, webDb.jsDatabase);
  }
}
