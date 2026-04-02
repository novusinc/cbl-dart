/// Helper functions for converting documents between JS and Dart on web.
///
/// Provides conversion between JS document objects from @couchbase/lite-js
/// and the `DelegateDocument`/`WebDocumentDelegate` types used by the new
/// `cbl_web` architecture.
library;

import 'dart:js_interop';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart';

import '../bindings/cbl_js_bindings.dart';
import '../support/js_interop_utils.dart';
import 'web_document_delegate.dart';

/// Converts a JS document to a [DelegateDocument] via [WebDocumentDelegate].
///
/// Extracts metadata (id, revisionId, sequence) from the JS document's
/// metadata, then converts the JSON body to a Dart map for property storage.
Document jsDocumentToDart(JSDocument jsDoc) {
  final delegate = _delegateFromJS(jsDoc);
  return DelegateDocument(delegate);
}

/// Converts a JS document to a [MutableDelegateDocument].
MutableDocument jsDocumentToMutable(JSDocument jsDoc) {
  final delegate = _delegateFromJS(jsDoc);
  return MutableDelegateDocument.fromDelegate(delegate);
}

WebDocumentDelegate _delegateFromJS(JSDocument jsDoc) {
  final docMeta = meta(jsDoc);
  final id = docMeta.id.toDartString;
  final revisionId = docMeta.rev?.toDartString;
  final sequence = docMeta.sequence?.toDartInt ?? 0;
  final data = jsObjectToDartMap(jsDoc.toJSON());

  // Remove metadata keys that are stored separately in the delegate.
  data.remove('_id');
  data.remove('_rev');
  data.remove('_sequence');

  return WebDocumentDelegate(
    id: id,
    revisionId: revisionId,
    sequence: sequence,
    data: data,
  );
}

/// Converts a Dart [Document] to a plain JS object for saving.
///
/// CBL-JS documents are plain JavaScript objects, not class instances.
/// The document ID is stored as `_id` in the JS object, and
/// `collection.save()` accepts this plain object format.
///
/// SECURITY: Validates and sanitizes data before sending to JS.
JSObject documentToJS(Document document) {
  final map = document.toPlainMap();

  // SECURITY: Validate document data.
  _validateDocumentData(map);

  // Include the document ID in the plain object.
  final jsMap = <String, Object?>{
    '_id': document.id,
    ...map,
  };

  return dartMapToJSObject(jsMap);
}

// === Security validation ===================================================

/// Validates document data structure and content.
void _validateDocumentData(Map<String, Object?> data) {
  if (data.length > 10000) {
    throw ArgumentError('Document has too many properties (max 10000)');
  }

  for (final key in data.keys) {
    if (_isReservedKey(key)) {
      throw ArgumentError('Document contains reserved key: $key');
    }
    if (!_isValidKey(key)) {
      throw ArgumentError('Document contains invalid key: $key');
    }
  }

  _validateNestingDepth(data, 0);
}

/// Validates nesting depth to prevent stack overflow.
void _validateNestingDepth(Map<String, Object?> data, int depth) {
  const maxDepth = 20;

  if (depth > maxDepth) {
    throw ArgumentError('Document nesting exceeds maximum depth of $maxDepth');
  }

  for (final value in data.values) {
    if (value is Map<String, Object?>) {
      _validateNestingDepth(value, depth + 1);
    } else if (value is List) {
      for (final item in value) {
        if (item is Map<String, Object?>) {
          _validateNestingDepth(item, depth + 1);
        }
      }
    }
  }
}

/// Checks if a key is reserved by Couchbase Lite.
bool _isReservedKey(String key) =>
    key == '_id' ||
    key == '_rev' ||
    key == '_sequence' ||
    key == '_deleted' ||
    key == '_attachments' ||
    key == '_removed';

/// Validates key format.
bool _isValidKey(String key) {
  if (key.isEmpty) return false;
  if (key.length > 1024) return false;

  // Prevent control characters.
  for (final codeUnit in key.codeUnits) {
    if (codeUnit < 32 || codeUnit == 127) return false;
  }

  return true;
}
