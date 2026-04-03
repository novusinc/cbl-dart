/// Type-safe JS event bindings.
///
/// These replace unsafe dynamic property access with proper extension types.
library;

import 'dart:js_interop';

/// Collection change event from @couchbase/lite-js.
///
/// CBL-JS delivers this as a `Map<DocID, DocumentChange>` — a native JS Map
/// object, NOT a plain object with a `documentIDs` property. Iterate the keys
/// via `Array.from(map.keys())` (use `jsArrayFrom` from js_interop_utils.dart).
@JS()
extension type JSCollectionChangeEvent._(JSObject _) implements JSObject {
  // No direct property accessors — treat as an opaque JS Map.
  // Use jsArrayFrom((event as JSObject).callMethod('keys'.toJS)) to get IDs.
}

/// Document change event from @couchbase/lite-js.
@JS()
extension type JSDocumentChangeEvent._(JSObject _) implements JSObject {
  /// The document ID that changed.
  external JSString get id;
  
  /// The revision ID (if available).
  external JSString? get rev;
  
  /// The sequence number.
  external JSNumber? get sequence;
  
  /// Whether the document was deleted.
  external JSBoolean? get deleted;
}

/// Query change event from @couchbase/lite-js.
@JS()
extension type JSQueryChangeEvent._(JSObject _) implements JSObject {
  /// The query that changed.
  external JSAny get query;
  
  /// The new results (if available).
  external JSArray<JSAny>? get results;
}

/// Replicator change event from @couchbase/lite-js.
@JS()
extension type JSReplicatorChangeEvent._(JSObject _) implements JSObject {
  /// The current status.
  external JSAny get status;
}

/// JavaScript Error object with standard properties.
@JS()
extension type JSError._(JSObject _) implements JSObject {
  /// Error name (e.g., 'TypeError', 'DatabaseError').
  external JSString? get name;
  
  /// Error message.
  external JSString? get message;
  
  /// Error code (if available).
  external JSAny? get code;
  
  /// Stack trace (if available).
  external JSString? get stack;
  
  /// Query string (for query errors).
  external JSString? get query;
  
  /// Error position (for query errors).
  external JSNumber? get position;
}
