import 'package:cbl/cbl.dart';

import '../couchbase_lite_web.dart';

/// Web implementation of [AsyncReplicatorBackend].
///
/// Routes replicator operations to the Couchbase Lite JS API via JS interop.
/// Awaits [ensureWebInitialized] before proceeding.
final class WebAsyncReplicatorBackend implements AsyncReplicatorBackend {
  @override
  Future<AsyncReplicator> create(ReplicatorConfiguration config) async {
    await ensureWebInitialized();
    // TODO: Implement WebReplicator.create via JS interop.
    throw UnimplementedError('WebReplicator.create is not yet implemented.');
  }
}
