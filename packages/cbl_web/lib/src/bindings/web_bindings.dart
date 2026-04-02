import '../platform/web_platform.dart';

/// Web equivalent of CBLBindings from the native `cbl` package.
///
/// Singleton that holds reference to the loaded JS library and provides
/// edition detection.
final class WebBindings {
  WebBindings._(this.platform);

  static WebBindings? _instance;

  /// The current [WebBindings] instance.
  ///
  /// Throws if [CouchbaseLiteWeb.init] has not been called.
  static WebBindings get instance => _instance ??
      (throw StateError(
        'Couchbase Lite Web is not initialized. '
        'Call CouchbaseLiteWeb.init() first.',
      ));

  /// Initializes the [WebBindings] singleton.
  static void init(WebPlatform platform) {
    _instance = WebBindings._(platform);
  }

  /// The platform implementation that loaded the JS library.
  final WebPlatform platform;

  /// Whether the loaded JS library is the Enterprise Edition.
  bool get enterpriseEdition => platform.isEnterpriseEdition;

  /// The version of the loaded JS library.
  String get version => platform.version;
}
