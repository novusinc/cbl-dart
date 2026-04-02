// ignore_for_file: non_constant_identifier_names

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'cbl_js_document.dart';
import 'cbl_js_query.dart';

/// JS Database class binding
@JS('Database')
extension type JSDatabase._(JSObject _) implements JSObject {
  /// Opens a database with the given configuration
  external static JSPromise<JSDatabase> open(JSAny config);
  
  /// Closes the database
  external void close();
  
  /// Gets the database name
  external JSString get name;
  
  /// Gets the database path
  external JSString? get path;
  
  /// Gets the collections object
  external JSCollections get collection;
  
  /// Performs maintenance on the database
  external JSPromise performMaintenance(JSString maintenanceType);
  
  /// Creates a query
  external JSQuery createQuery(JSString query);
  
  /// Deletes a database by name
  external static JSPromise delete(JSString name);
  
  /// Gets a collection by name and scope
  external JSCollection getCollection(JSString name, JSString? scope);

  /// Changes the database encryption key (Enterprise Edition).
  /// Pass null/undefined to remove encryption.
  external JSPromise changeEncryptionKey(JSString? newPassword);

  /// Closes and deletes the database in one operation.
  external JSPromise closeAndDelete();

  /// Decrypts a previously encrypted database using the given password.
  external JSPromise decrypt(JSString password);

  /// Reopens the database, optionally with a new configuration.
  external JSPromise<JSDatabase> reopen([JSAny? config]);

  /// Returns the number of blobs stored in the database.
  external JSPromise<JSNumber> countBlobs();

  /// Enables debug mode for verbose SDK logging.
  external static JSVoid debugMode();

  /// Configures the database to use IndexedDB as the storage engine.
  /// Must be called before opening a database.
  external static JSVoid useIndexedDB();
}

/// JS Collections accessor binding
@JS()
extension type JSCollections._(JSObject _) implements JSObject {
  // Collections are accessed by name using indexer syntax
  // SECURITY: Type-safe indexer instead of getProperty()
  @JS('[]')
  external JSCollection? get(JSString name);
}

/// JS Collection class binding
@JS()
extension type JSCollection._(JSObject _) implements JSObject {
  /// Gets a document by ID
  external JSPromise<JSDocument?> getDocument(JSDocID docId);
  
  /// Gets a document by ID (alternative name)
  external JSPromise<JSDocument?> get(JSString id);
  
  /// Creates a new document
  external JSDocument createDocument(JSString? id, JSAny? data);
  
  /// Saves a document (plain JS object).
  external JSPromise save(JSObject document, [JSFunction? conflictHandler]);

  /// Deletes a document (plain JS object).
  external JSPromise delete(JSObject document);
  
  /// Gets the document count
  external JSPromise<JSNumber> get count;
  
  /// Adds a change listener
  external JSChangeListenerToken addChangeListener(JSFunction callback);
  
  /// Removes a change listener
  external void removeChangeListener(JSChangeListenerToken token);
  
  /// Adds a document change listener
  external JSChangeListenerToken addDocumentChangeListener(
    JSDocID docId,
    JSFunction callback,
  );
  
  /// Removes a document change listener
  external void removeDocumentChangeListener(JSChangeListenerToken token);
  
  /// Creates an index
  external JSPromise createIndex(JSString name, JSAny indexConfig);
  
  /// Deletes an index
  external JSPromise deleteIndex(JSString name);
  
  /// Gets all index names
  external JSPromise<JSArray<JSString>> get indexes;
  
  /// Sets document expiration.
  external JSPromise setDocumentExpiration(
    JSObject document,
    JSAny? expiration,
  );

  /// Gets document expiration.
  external JSPromise<JSAny?> getDocumentExpiration(JSObject document);
  
  /// Updates multiple documents in a batch.
  external JSPromise updateMultiple(JSAny options);

  /// Purges a document by ID (permanently removes, not a soft delete).
  external JSPromise purge(JSDocID docId);

  /// Purges multiple documents by ID.
  external JSPromise purgeMultiple(JSArray<JSString> docIds, [JSAny? options]);

  /// Returns all document IDs in the collection.
  external JSPromise<JSArray<JSString>> documentIDs([JSAny? options]);

  /// Returns IDs of deleted documents.
  external JSPromise<JSArray<JSString>> deletedDocumentIDs([JSAny? options]);

  /// Iterates over each document in the collection.
  /// The callback receives the document and its metadata.
  external JSPromise eachDocument(JSFunction callback);
}

/// JS Document ID wrapper
@JS('DocID')
extension type JSDocID._(JSObject _) implements JSObject {
  external factory JSDocID(JSString id);
}

/// JS Change listener token
@JS()
extension type JSChangeListenerToken._(JSObject _) implements JSObject {
  external void remove();
}

/// SECURITY: Collection accessor with validation.
///
/// Note: Uses getProperty from js_interop_unsafe because collections are
/// accessed by dynamic names. This is safe because:
/// 1. Collection names are validated (length, format)
/// 2. Names come from trusted DatabaseConfig, not arbitrary user input
/// 3. The alternative (defining all possible collections) is impractical
JSCollection getCollectionDynamic(JSCollections collections, String name) {
  // SECURITY: Validate collection name format
  if (name.isEmpty || name.length > 251) {
    throw ArgumentError('Invalid collection name: $name');
  }
  
  // Collection names must follow Couchbase rules:
  // - Only A-Z, a-z, 0-9, _, -, %
  // - Cannot start with _ or %
  if (!_isValidCollectionName(name)) {
    throw ArgumentError(
      'Invalid collection name format: $name. '
      'Must contain only A-Z, a-z, 0-9, _, -, % and not start with _ or %',
    );
  }
  
  // Use getProperty with validated name
  final collection = (collections as JSObject).getProperty(name.toJS);
  
  if (collection == null) {
    throw ArgumentError('Collection not found: $name');
  }
  
  return collection as JSCollection;
}

/// SECURITY: Validates collection name follows Couchbase Lite rules.
bool _isValidCollectionName(String name) {
  if (name.startsWith('_') || name.startsWith('%')) {
    return false;
  }
  
  final validChars = RegExp(r'^[A-Za-z0-9_\-%]+$');
  return validChars.hasMatch(name);
}
