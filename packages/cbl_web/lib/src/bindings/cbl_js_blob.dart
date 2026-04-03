import 'dart:js_interop';

/// JS Blob class binding.
///
/// Maps to the `NewBlob` constructor in the CBL-JS SDK.
/// CBL-JS: `new NewBlob(contents: Uint8Array, content_type?: string)`
@JS('NewBlob')
extension type JSBlob._(JSObject _) implements JSObject {
  /// Creates a new blob from a Uint8Array.
  /// `content_type` is optional — omit to let CBL-JS infer or leave unset.
  external factory JSBlob(JSUint8Array contents, [JSString? contentType]);

  /// Gets the MIME content type. JS property name is `content_type`.
  @JS('content_type')
  external JSString? get contentType;

  /// Gets the blob length in bytes.
  external JSNumber get length;

  /// Gets the blob SHA-1 digest.
  external JSString? get digest;

  /// Returns the blob content as a Uint8Array.
  /// CBL-JS: `getContents(): Promise<Uint8Array>`
  external JSPromise<JSUint8Array> getContents();
}
