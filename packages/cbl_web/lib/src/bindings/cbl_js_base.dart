import 'dart:js_interop';

import 'cbl_js_document.dart';
import 'cbl_js_query.dart';

/// JS Database class binding.
///
/// CBL-JS v1.0 API — sourced from installed package .d.ts files.
@JS('Database')
extension type JSDatabase._(JSObject _) implements JSObject {
  /// Opens a database. Config requires `name`, `version`, and `collections`.
  external static JSPromise<JSDatabase> open(JSAny config);

  /// Closes the database (synchronous).
  external void close();

  /// Gets the database name.
  external JSString get name;

  /// Performs maintenance on the database.
  /// CBL-JS only supports `'compact'` — all other types must be guarded.
  external JSPromise performMaintenance(JSString maintenanceType);

  /// Creates a query.
  external JSQuery createQuery(JSString query);

  /// Deletes a database by name.
  external static JSPromise delete(JSString name);

  /// Gets a collection by name.
  /// CBL-JS: `getCollection(name: string): Collection` — no scope param.
  external JSCollection getCollection(JSString name);

  /// Changes the database encryption key. Pass null to remove encryption.
  external JSPromise changeEncryptionKey(JSString? newPassword);

  /// Closes and deletes the database in one operation.
  external JSPromise closeAndDelete();

  /// Decrypts a previously encrypted database.
  /// CBL-JS `decrypt()` takes no parameters.
  external JSPromise decrypt();

  /// Reopens the database with an optional new password.
  /// CBL-JS signature: `reopen(password?: string): Promise<void>`.
  external JSPromise reopen([JSString? password]);

  /// Returns the number of blobs stored in the database.
  external JSPromise<JSNumber> countBlobs();

  /// Enables or disables verbose SDK debug logging.
  /// Must be called before opening a database.
  external static void debugMode(JSBoolean debug);

  /// Configures the database to use a custom IndexedDB factory.
  /// Must be called before opening a database.
  /// CBL-JS: `useIndexedDB(indexedDB, idbKeyRange): void`
  external static void useIndexedDB(JSAny indexedDB, JSAny idbKeyRange);
}

/// JS Collection class binding.
///
/// CBL-JS v1.0 — documents are plain JS objects typed as `CBLDocument`.
@JS()
extension type JSCollection._(JSObject _) implements JSObject {
  /// Gets a document by ID. Returns undefined if not found.
  /// CBL-JS: `getDocument(id: DocID): Promise<CBLDocument | undefined>`
  external JSPromise<JSDocument?> getDocument(JSString id);

  /// Creates a new document.
  external JSDocument createDocument(JSString? id, JSAny? data);

  /// Saves a document (plain JS object).
  external JSPromise save(JSObject document, [JSFunction? conflictHandler]);

  /// Deletes a document (plain JS object).
  external JSPromise delete(JSObject document);

  /// Returns the document count.
  /// CBL-JS: `count(what?: 'docs'|'deleted'|'includeDeleted'): Promise<number>`
  external JSPromise<JSNumber> count([JSString? what]);

  /// Adds a change listener.
  /// Callback receives `Map<DocID, DocumentChange>` — a JS Map object.
  external JSChangeListenerToken addChangeListener(JSFunction callback);

  /// Removes a change listener.
  external void removeChangeListener(JSChangeListenerToken token);

  /// Adds a document change listener.
  external JSChangeListenerToken addDocumentChangeListener(
    JSString docId,
    JSFunction callback,
  );

  /// Removes a document change listener.
  external void removeDocumentChangeListener(JSChangeListenerToken token);

  /// Sets document expiration.
  external JSPromise setDocumentExpiration(
    JSObject document,
    JSAny? expiration,
  );

  /// Gets document expiration.
  external JSPromise<JSAny?> getDocumentExpiration(JSObject document);

  /// Updates multiple documents in a batch.
  external JSPromise updateMultiple(JSAny options);

  /// Purges a document by ID (permanently removes, no tombstone).
  external JSPromise purge(JSString docId);

  /// Purges multiple documents by ID.
  external JSPromise purgeMultiple(JSArray<JSString> docIds, [JSAny? options]);

  /// Returns all document IDs in the collection.
  external JSPromise<JSArray<JSString>> documentIDs([JSAny? options]);

  /// Returns IDs of deleted documents.
  external JSPromise<JSArray<JSString>> deletedDocumentIDs([JSAny? options]);

  /// Iterates over each document in the collection.
  external JSPromise eachDocument(JSFunction callback);
}

/// JS Change listener token.
@JS()
extension type JSChangeListenerToken._(JSObject _) implements JSObject {
  external void remove();
}
