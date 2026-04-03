import 'dart:async';
import 'dart:js_interop';

import 'package:cbl/cbl.dart';

import '../bindings/cbl_js_bindings.dart';
import '../support/js_interop_utils.dart';
import '../support/web_errors.dart';

/// Web-specific blob wrapper.
///
/// On web, blobs are handled differently than native platforms.
/// We create standard cbl Blob instances and track JSBlob separately.
final class WebBlob {
  WebBlob._(this.jsBlob);

  /// The underlying JS blob.
  final JSBlob jsBlob;

  /// Creates a WebBlob from a JSBlob.
  static Future<Blob> fromJS(JSBlob jsBlob) async {
    final contentType =
        jsBlob.contentType?.toDartString ?? 'application/octet-stream';
    final buffer = await jsBlob.getContents().toDartSafe();
    final content = buffer.toDart.asUint8List();
    
    // SECURITY: Validate content size
    if (content.length > 20 * 1024 * 1024) {
      throw ArgumentError(
        'Blob content exceeds maximum size of 20MB',
      );
    }
    
    return Blob.fromData(contentType, content);
  }

  /// Creates a JSBlob from a Dart Blob for saving.
  static Future<JSBlob> toJS(Blob blob) async {
    final contentType = blob.contentType ?? 'application/octet-stream';
    
    // SECURITY: Validate content type
    if (contentType.isEmpty || contentType.length > 255) {
      throw ArgumentError('Invalid content type');
    }
    
    final content = await blob.content();
    
    // SECURITY: Validate content size
    if (content.length > 20 * 1024 * 1024) {
      throw ArgumentError(
        'Blob content exceeds maximum size of 20MB',
      );
    }
    
    // CBL-JS NewBlob constructor: (data, contentType)
    return JSBlob(content.toJS, contentType.toJS);
  }
}
