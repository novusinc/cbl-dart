import 'couchbase_lite_web.dart';

/// Flutter web plugin entry point for `cbl_web`.
///
/// Flutter calls [registerWith] automatically before user code runs. This
/// starts WASM loading in the background so that by the time the first
/// [Database.openAsync] call is made, initialization is either already
/// complete or underway.
///
/// The [registrar] parameter is typed as [dynamic] to avoid a dependency on
/// `flutter_web_plugins` — `cbl_web` uses JS interop directly and does not
/// need a method channel.
class CblWebPlugin {
  static void registerWith(dynamic registrar) {
    // Start initialization eagerly so WASM is loaded in the background.
    // All backend operations await ensureWebInitialized() before proceeding,
    // so there is no race between this fire-and-forget call and the first
    // database operation.
    ensureWebInitialized();
  }
}
