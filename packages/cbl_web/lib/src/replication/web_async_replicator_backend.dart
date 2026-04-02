import 'package:cbl/cbl.dart';

import '../couchbase_lite_web.dart';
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

    // Find the open WebDatabase for the collections being replicated.
    final webDb = WebDatabaseRegistry.any;
    if (webDb == null) {
      throw StateError(
        'No WebDatabase is currently open. '
        'Open a database before creating a replicator.',
      );
    }

    return WebReplicator.create(config, webDb.jsDatabase);
  }
}
