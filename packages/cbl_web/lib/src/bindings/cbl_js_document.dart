import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// JS Document class binding
@JS()
extension type JSDocument._(JSObject _) implements JSObject {
  /// Gets the document ID
  external JSString? get id;
  
  /// Gets the document revision ID
  external JSString? get rev;
  
  /// Gets the document sequence
  external JSNumber? get sequence;
  
  /// Converts document to plain JSON object
  external JSObject toJSON();
  
  /// Checks if property exists
  external JSBoolean hasOwnProperty(JSString key);
}

/// JS MutableDocument class binding
@JS()
extension type JSMutableDocument._(JSObject _) implements JSDocument {
  external factory JSMutableDocument(JSString? id);
}

/// SECURITY: Document property accessor with validation.
///
/// Uses js_interop_unsafe.getProperty() because:
/// - Document properties are user-defined and unknown at compile time
/// - This is the intended use case for getProperty
/// - We validate all keys to prevent misuse
JSAny? getDocumentProperty(JSDocument doc, String key) {
  // SECURITY: Validate key before accessing
  _validatePropertyKey(key);
  
  return (doc as JSObject).getProperty(key.toJS);
}

/// SECURITY: Document property setter with validation.
///
/// Uses js_interop_unsafe.setProperty() with strict validation.
void setDocumentProperty(JSDocument doc, String key, JSAny? value) {
  // SECURITY: Validate before setting
  _validatePropertyKey(key);
  _validatePropertyValue(value);
  
  (doc as JSObject).setProperty(key.toJS, value);
}

/// SECURITY: Document property deletion with validation.
///
/// Uses js_interop_unsafe.delete() with key validation.
void deleteDocumentProperty(JSDocument doc, String key) {
  // SECURITY: Validate key before deleting
  _validatePropertyKey(key);
  
  (doc as JSObject).delete(key.toJS);
}

/// SECURITY: Validates property keys.
void _validatePropertyKey(String key) {
  // Reserved keys that should never be modified
  const reservedKeys = ['_id', '_rev', '_sequence', '_deleted'];
  
  if (reservedKeys.contains(key)) {
    throw ArgumentError(
      'Cannot modify reserved property: $key. '
      'Reserved keys: ${reservedKeys.join(', ')}',
    );
  }
  
  // Basic format validation
  if (key.isEmpty) {
    throw ArgumentError('Property key cannot be empty');
  }
  
  if (key.length > 1024) {
    throw ArgumentError('Property key too long (max 1024 characters)');
  }
}

/// SECURITY: Validates property values.
void _validatePropertyValue(JSAny? value) {
  // Value validation is primarily done in web_document_helpers.dart
  // This is a basic sanity check
  if (value == null) return;
  
  // Check for invalid numbers
  if (value is JSNumber) {
    final num = value.toDartDouble;
    if (num.isNaN || num.isInfinite) {
      throw ArgumentError('Invalid number value: NaN or Infinite not allowed');
    }
  }
}

/// JS meta function to get document metadata
@JS('meta')
external JSDocumentMeta meta(JSDocument document);

/// JS Document metadata
@JS()
extension type JSDocumentMeta._(JSObject _) implements JSObject {
  external JSString get id;
  external JSString? get rev;
  external JSNumber? get sequence;
  external JSBoolean? get deleted;
}
