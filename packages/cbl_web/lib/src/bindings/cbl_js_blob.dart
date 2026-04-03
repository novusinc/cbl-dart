import 'dart:js_interop';

/// JS Blob class binding.
///
/// Maps to the `NewBlob` constructor in the CBL-JS SDK:
/// `new NewBlob(data, contentType)`
@JS('NewBlob')
extension type JSBlob._(JSObject _) implements JSObject {
  /// Creates a new blob. CBL-JS expects (data, contentType) parameter order.
  external factory JSBlob(JSAny data, JSString contentType);

  /// Gets the content type.
  external JSString? get contentType;

  /// Gets the blob length.
  external JSNumber get length;

  /// Gets the blob digest.
  external JSString? get digest;

  /// Gets the blob content as ArrayBuffer.
  external JSPromise<JSArrayBuffer> getContents();
}
