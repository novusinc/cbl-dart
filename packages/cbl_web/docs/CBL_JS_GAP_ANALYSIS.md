# Gap Analysis: cbl_web vs @couchbase/lite-js v1.0 API

*Last updated: 2026-04-03 — all 21 gaps fixed*

## Context

Comparing our `cbl_web` JS bindings and implementations against the installed
`@couchbase/lite-js` v1.0 package at
`packages/cbl_web_ce/node_modules/@couchbase/lite-js/` and the TypeDoc API
reference at `docs.couchbase.com/mobile/1.0.0/couchbase-lite-js/`.

**Key architectural difference:** CBL-JS uses plain JS objects for documents
(not Document/MutableDocument classes). Document metadata is accessed via a
standalone `meta(doc)` function returning `DocumentMeta<D>`. Our
`web_document_helpers.dart` converts between JS objects and
`WebDocumentDelegate`, and `documentToJS()` produces plain JS objects.

---

## Database API

| CBL-JS Method | Our Binding | Our Implementation | Status |
|---|---|---|---|
| `static open(config)` | `JSDatabase.open()` | `WebDatabase.open()` | Fixed — `version: 1` added; `collections` always included |
| `close()` | `JSDatabase.close()` | `WebDatabase.close()` | Done |
| `static delete(name)` | `JSDatabase.delete()` | `WebDatabase.remove()` | Done |
| `closeAndDelete()` | `JSDatabase.closeAndDelete()` | `WebDatabase.delete()` | Done |
| `createQuery(sql)` | `JSDatabase.createQuery()` | `WebDatabase.createQuery()` | Done |
| `getCollection(name)` | `JSDatabase.getCollection(name, scope?)` | `WebDatabase.collection()` | Fixed — `scope` param removed from binding; `collection` singular getter removed |
| `changeEncryptionKey(pw?)` | `JSDatabase.changeEncryptionKey()` | `WebDatabase.changeEncryptionKey()` | Done |
| `decrypt()` | `JSDatabase.decrypt()` | `WebDatabase.decrypt()` | Done (web-only) |
| `performMaintenance('compact')` | `JSDatabase.performMaintenance()` | `WebDatabase.performMaintenance()` | Fixed — guard throws UnsupportedError for non-compact types |
| `reopen(password?)` | `JSDatabase.reopen([config?])` | `WebDatabase.reopen()` | Fixed — binding returns `JSPromise`; param is `JSString?` password |
| `countBlobs()` | `JSDatabase.countBlobs()` | `WebDatabase.countBlobs()` | Done (web-only) |
| `static debugMode(debug)` | `JSDatabase.debugMode()` | `WebDatabase.debugMode()` | Fixed — binding accepts `JSBoolean debug`; Dart method accepts `{bool enabled}` |
| `static useIndexedDB(idb, range)` | `JSDatabase.useIndexedDB()` | `WebDatabase.useIndexedDB()` | Fixed — binding accepts `(JSAny indexedDB, JSAny idbKeyRange)` |
| `name` getter | `JSDatabase.name` | `WebDatabase.name` | Done |
| `path` getter | `JSDatabase.path` | `WebDatabase.path` | Fixed — `path` getter returns `null` directly; binding removed |

---

## Collection API

| CBL-JS Method | Our Binding | Our Implementation | Status |
|---|---|---|---|
| `getDocument(docId)` | `JSCollection.get()` + `getDocument(JSDocID)` | `WebCollection.document()` | Fixed — `get()` removed; `getDocument(JSString)` used everywhere |
| `createDocument(id?, data?)` | `JSCollection.createDocument()` | Not used — we use plain objects + `save()` | See note |
| `save(doc, conflictHandler?)` | `JSCollection.save()` | `WebCollection.saveDocument()` + `saveDocumentWithConflictHandler()` | Fixed — handler returns `'replace'`/`'revert'` strings |
| `delete(doc)` | `JSCollection.delete()` | `WebCollection.deleteDocument()` | Done |
| `purge(docId)` | `JSCollection.purge(JSDocID)` | `WebCollection.purgeDocumentById()` | Fixed — `JSDocID` removed; uses plain `id.toJS` |
| `purgeMultiple(ids, opts?)` | `JSCollection.purgeMultiple()` | `WebCollection.purgeMultiple()` | Done (web-only) |
| `count(what?)` | `JSCollection.count` (getter) | `WebCollection.count` | Fixed — binding changed to `count([JSString? what])` method |
| `documentIDs(opts?)` | `JSCollection.documentIDs()` | `WebCollection.documentIDs()` | Done (web-only) |
| `deletedDocumentIDs(opts?)` | `JSCollection.deletedDocumentIDs()` | `WebCollection.deletedDocumentIDs()` | Done (web-only) |
| `eachDocument(callback)` | `JSCollection.eachDocument()` | `WebCollection.eachDocument()` | Done (web-only) |
| `updateMultiple(options)` | `JSCollection.updateMultiple()` | Binding exists, not used in `inBatch()` | Bound |
| `addChangeListener(cb)` | `JSCollection.addChangeListener()` | `WebCollection.addChangeListener()` | Fixed — callback iterates JS Map keys via `jsArrayFrom` |
| `addDocumentChangeListener(id, cb)` | `JSCollection.addDocumentChangeListener(JSDocID, cb)` | `WebCollection.addDocumentChangeListener()` | Fixed — uses plain `id.toJS` |
| `setDocumentExpiration(doc, ttl)` | `JSCollection.setDocumentExpiration()` | `WebCollection.setDocumentExpiration()` | Done |
| `getDocumentExpiration(doc)` | `JSCollection.getDocumentExpiration()` | `WebCollection.getDocumentExpiration()` | Done |
| `indexes` | Not in CBL-JS public API | `WebCollection.indexes` | Fixed — throws UnsupportedError (not in CBL-JS public API) |
| `deleteIndex` | Not in CBL-JS public API | `WebCollection.deleteIndex()` | Fixed — throws UnsupportedError (not in CBL-JS public API) |

**Note on `createDocument()` vs `save()`:** In CBL-JS, documents are plain JS
objects. Our `documentToJS()` builds a plain JS object with `_id` and calls
`collection.save()`. This matches CBL-JS's expected usage pattern —
`createDocument()` is a convenience wrapper that is not required.

---

## Document API

CBL-JS uses plain JS objects for documents — no Document/MutableDocument
classes. Metadata is accessed via `meta(doc)`.

| CBL-JS Feature | Our Binding | Our Implementation | Status |
|---|---|---|---|
| `meta(doc)` → `DocumentMeta` | `meta()` in `cbl_js_document.dart` | Used in `web_document_helpers.dart` | Done |
| `meta.id` | `JSDocumentMeta.id` | Used | Done |
| `meta.revisionID` | `JSDocumentMeta.rev` | Used | Done |
| `meta.sequence` | `JSDocumentMeta.sequence` | Used | Done |
| `meta.body` | Not bound | Not needed — we use `toJSON()` | N/A |
| `meta.setBody(body)` | Not bound | Not needed | N/A |
| `meta.collection` | Not bound | Not needed | N/A |
| `DocID(string)` branded type | `JSDocID` extension type | Used | Fixed — `JSDocID` extension type removed; plain strings used |

---

## Query API

| CBL-JS Method | Our Binding | Our Implementation | Status |
|---|---|---|---|
| `execute()` | `JSQuery.execute()` | `WebQuery.execute()` | Done |
| `addChangeListener(cb)` | `JSQuery.addChangeListener()` | `WebQuery.addChangeListener()` | Done |
| *(no removeChangeListener on Query)* | `JSQuery.removeChangeListener()` bound | `WebQuery.removeChangeListener()` uses token | Fixed — binding removed; `changes()` uses `jsToken.remove()` |
| `explanation` (property) | `JSQuery.explanation` | `WebQuery.explain()` | Done |
| `parameters` (get/set) | `JSQuery.parameters` | `WebQuery.setParameters()` + `setParametersFromMap()` | Done |
| `columnNames` | `JSQuery.columnNames` | `WebQuery.columnNames` | Done (web-only) |
| `parameterNames` (Set) | `JSQuery.parameterNames` (Array) | `WebQuery.parameterNames` | Fixed — binding returns `JSObject?`; iterated via `jsArrayFrom` |
| `interrupt()` | `JSQuery.interrupt()` | `WebQuery.interrupt()` | Done (web-only) |
| `registerUserFunction(name, fn)` | `JSQuery.registerUserFunction()` (static) | `WebQuery.registerUserFunction()` | Fixed — calls top-level `jsRegisterUserFunction` binding |

---

## Replicator API

| CBL-JS Feature | Our Binding | Our Implementation | Status |
|---|---|---|---|
| `new Replicator(config)` | `JSReplicator(config)` | `WebReplicator.create()` | Done |
| `run()` | `JSReplicator.run()` | `WebReplicator.start()` (calls `run()`) | Done |
| `stop()` (synchronous void) | `JSReplicator.stop()` (JSPromise) | `WebReplicator.stop()` | Fixed — binding changed to `void stop()`; callers updated |
| `status` getter | `JSReplicator.status` | `WebReplicator.status` | Done |
| `onStatusChange` (property) | `JSReplicator.onStatusChange` setter | Installed on `start()` | Done |
| `onDocuments(col, dir, docs)` (3 params) | `JSReplicator.onDocuments` setter | Installed on `start()` | Fixed — 3-param callback `(col, direction, docs)`; uses `docID` |

### ReplicatorConfig

Config is built as a plain JS object via `dartMapToJSObject()` in
`_buildJSConfig()`.

| CBL-JS Config Field | Passed Through? | Status |
|---|---|---|
| `database` | Yes — via `WebDatabaseRegistry` | Done |
| `url` | Yes — from `UrlEndpoint.url` | Done |
| `credentials` `{ username, password }` | Yes — from `BasicAuthenticator` | Done |
| `collections` (nested per-collection push/pull) | Yes — from `ReplicatorConfiguration.collections` | Done |

### Per-Collection Config

| CBL-JS Field | Passed Through? | Status |
|---|---|---|
| `push.continuous` | Yes — from `ReplicatorConfiguration.continuous` | Done |
| `push.filter` | Yes — from `CollectionConfiguration.pushFilter` | Done |
| `pull.continuous` | Yes | Done |
| `pull.channels` | Yes — from `CollectionConfiguration.channels` | Done |
| `pull.conflictResolver` | Yes — from `CollectionConfiguration.conflictResolver` | Done |
| `pull.filter` | Yes — from `CollectionConfiguration.pullFilter` | Done |
| `pull.enableAutoPurge` | Not yet — needs `ReplicatorConfiguration.enableAutoPurge` | Remaining |
| `documentIDs` | Yes — from `CollectionConfiguration.documentIds` | Done |
| `resetCheckpoint` | Not yet — `start({reset: true})` throws UnsupportedError | Remaining |

---

## Blob API

| CBL-JS Feature | Our Binding | Our Implementation | Status |
|---|---|---|---|
| `new NewBlob(contents, content_type?)` | `JSBlob(JSAny data, JSString contentType)` | `WebBlob.toJS()` | Fixed — constructor is `JSBlob(JSUint8Array, [JSString?])` |
| `blob.getContents(): Promise<Uint8Array>` | `JSBlob.getContents(): JSPromise<JSArrayBuffer>` | `WebBlob.fromJS()` | Fixed — binding returns `JSUint8Array`; `fromJS` uses `.toDart` |
| `blob.content_type` (underscore) | `JSBlob.contentType` (camelCase, no @JS annotation) | Used | Fixed — `@JS('content_type')` annotation added to getter |
| `blob.length` | `JSBlob.length` | Bound | Done |
| `blob.digest` | `JSBlob.digest` | Bound | Done |

---

## Error Classes

| CBL-JS Error | Our Handling | Status |
|---|---|---|
| `ConflictError` | Mapped → `DatabaseException(conflict)` | Done |
| `MultipleConflictsError` | Mapped → `DatabaseException(conflict)` | Done |
| `EncryptionError` | Mapped → `DatabaseException(crypto)` | Done |
| `N1QLParseError` | Mapped → `DatabaseException(invalidQuery)` | Done |
| `InterruptedQueryError` | Mapped → `DatabaseException(unexpectedError)` | Done |
| `ReplicatorError` | Mapped → `NetworkException` | Done |
| `NotFoundError` | Mapped → `DatabaseException(notFound)` | Done |
| `QuotaExceededError` | Mapped → `DatabaseException(iOError)` | Done |

---

## Standalone Functions/Constants

| CBL-JS Feature | Our Binding | Status |
|---|---|---|
| `meta(doc)` | `meta()` in `cbl_js_document.dart` | Done |
| `DocID(id)` | `JSDocID(id)` | Fixed — `JSDocID` removed; plain strings used |
| `LastWriteWins` | `jsLastWriteWins` in `cbl_js_constants.dart` | Bound |
| `MostWritesWins` | `jsMostWritesWins` in `cbl_js_constants.dart` | Bound |
| `RegisterUserFunction` | Via `WebQuery.registerUserFunction()` | Fixed — calls top-level `jsRegisterUserFunction` binding |
| `APIVersion` | `jsAPIVersion` in `cbl_js_constants.dart` | Bound |
| `Version` | `jsVersion` in `cbl_js_constants.dart` | Bound |
| `DefaultCollectionName` | `jsDefaultCollectionName` | Bound |
| `LogCategory` | `jsLogCategory` | Bound |
| `ValueIndex` / `ArrayIndex` | `jsValueIndex` / `jsArrayIndex` | Bound |

---

## ListenerToken

| CBL-JS Feature | Our Implementation | Status |
|---|---|---|
| `token.remove()` | `WebListenerToken.removeListener()` | Done |
| `token[Symbol.dispose]()` | N/A — Dart doesn't use Symbol.dispose | N/A |

---

## Remaining Items

| Item | Priority | Notes |
|---|---|---|
| `pull.enableAutoPurge` in replicator config | Low | Needs reading from `ReplicatorConfiguration.enableAutoPurge` |
| `resetCheckpoint` in per-collection replicator config | Low | CBL-JS per-collection reset; Dart API uses `start(reset: true)` which throws on web |

---

## Architectural Note: cbl Interfaces vs CBL-JS API

Our web classes (`WebDatabase`, `WebCollection`, `WebQuery`, `WebReplicator`)
implement interfaces defined in the `cbl` package (`AsyncDatabase`,
`AsyncCollection`, `AsyncQuery`, `AsyncReplicator`). These interfaces were
designed for the native C SDK and don't account for web-only features.

**Strategy for CBL-JS features not in `cbl` interfaces:**

1. **Features that map to existing interface methods** (e.g., `purge()` maps to
   `purgeDocumentById()`) — implement behind the interface method.

2. **Features with no interface equivalent** (e.g., `documentIDs()`,
   `interrupt()`, `registerUserFunction()`, `debugMode()`) — implement as
   additional public methods on the web classes. Users access them via:
   - Direct import: `import 'package:cbl_web/cbl_web.dart'`
   - Casting: `(collection as WebCollection).documentIDs()`
   - Web-only exports from `cbl_web.dart`

3. **Features where the JS API shape differs** (e.g., replicator config uses
   `url` not `target`, `credentials` not `authenticator`, nested
   `collections` object) — translate in our config-building code so the Dart
   API stays consistent with `cbl` while the JS calls use the correct names.

This approach keeps the cross-platform API stable while giving web developers
access to the full CBL-JS capability set.
