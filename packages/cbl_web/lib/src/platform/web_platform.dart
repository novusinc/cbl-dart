import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Platform abstraction for loading the Couchbase Lite JS library.
///
/// Detects which edition (CE or EE) is available and loads it.
/// This absorbs the functionality of the former `cbl_web_ce`,
/// `cbl_web_ee`, and `cbl_web_platform_interface` packages.
class WebPlatform {
  WebPlatform({
    required this.isEnterpriseEdition,
    required this.version,
  });

  /// Whether the loaded library is Enterprise Edition.
  final bool isEnterpriseEdition;

  /// The version of the loaded library.
  final String version;

  /// Detects which Couchbase Lite JS library is available.
  ///
  /// Checks for the enterprise edition first (couchbase-lite-ee.js), then
  /// falls back to the community edition (couchbase-lite.js).
  static WebPlatform detect() {
    // Check if the Database constructor is available in the global scope.
    // This indicates the JS library has been loaded (via script tag or
    // dart run cbl_web:setup).
    final isEE = _isGlobalDefined('CouchbaseLiteEE');
    final isCE = _isGlobalDefined('Database');

    if (isEE) {
      return WebPlatform(isEnterpriseEdition: true, version: _detectVersion());
    }
    if (isCE) {
      return WebPlatform(isEnterpriseEdition: false, version: _detectVersion());
    }

    throw StateError(
      'Couchbase Lite JS library not found. '
      'Run `dart run cbl_web:setup` to install it, then include the '
      'generated JS/WASM files in your web/ directory.',
    );
  }

  /// Loads and initializes the JS library.
  Future<void> initialize() async {
    // The JS/WASM files are expected to be loaded via script tags
    // in index.html (placed there by `dart run cbl_web:setup`).
    // No dynamic loading needed — just verify the library is ready.
    if (!_isGlobalDefined('Database')) {
      throw StateError(
        'Couchbase Lite JS library failed to initialize. '
        'Ensure the JS/WASM files are included in your web/ directory.',
      );
    }
  }

  static String _detectVersion() {
    // Try to read the version from the JS library if exposed.
    try {
      final version = _getGlobalProperty('CouchbaseLiteVersion');
      if (version != null) {
        return version;
      }
    } on Object catch (_) {
      // Version not available.
    }
    return 'unknown';
  }
}

/// Checks if a property is defined on the global object.
bool _isGlobalDefined(String name) {
  final value = globalContext.getProperty<JSAny?>(name.toJS);
  return value != null && !value.isUndefined;
}

/// Gets a string property from the global object.
String? _getGlobalProperty(String name) {
  final value = globalContext.getProperty<JSAny?>(name.toJS);
  if (value == null || value.isUndefined) {
    return null;
  }
  if (value.typeofEquals('string')) {
    return (value as JSString).toDart;
  }
  return value.toString();
}
