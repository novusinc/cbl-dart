/// Couchbase Lite web support using the Couchbase Lite JavaScript SDK.
///
/// This package provides a web backend for the `cbl` package, enabling
/// Couchbase Lite to run in the browser via `@couchbase/lite-js`.
///
/// ## Setup
///
/// 1. Add `cbl_web` to your `pubspec.yaml` dependencies.
/// 2. Run `dart run cbl_web:setup` to download the JS/WASM files.
/// 3. Use the same `Database.openAsync()` API as on native — initialization
///    happens automatically via Flutter's plugin registration hook.
///
/// ## Edition
///
/// The edition (Community or Enterprise) is configured via the same
/// `hooks.user_defines.cbl.edition` key used by the native `cbl` package:
///
/// ```yaml
/// hooks:
///   user_defines:
///     cbl:
///       edition: community  # or 'enterprise'
/// ```
///
/// ## Limitations
///
/// Couchbase Lite for JavaScript has some limitations compared to native.
/// See the [README](https://github.com/cbl-dart/cbl-dart/tree/main/packages/cbl_web)
/// for details on unsupported features.
library;

export 'src/cbl_web_plugin.dart' show CblWebPlugin;
export 'src/couchbase_lite_web.dart' show CouchbaseLiteWeb;
export 'src/support/edition.dart' show Edition, activeEdition, requireEnterprise;
export 'src/support/platform_support.dart'
    show requireNative, requireNativeQuery;
