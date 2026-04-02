# Couchbase Lite JavaScript SDK (@couchbase/lite-js) - Complete API Surface

Package: `@couchbase/lite-js` (version 1.0.0)
Source: https://docs.couchbase.com/mobile/1.0.0/couchbase-lite-js/
Generated from TypeDoc documentation, fetched 2026-04-02.

---

## ENUMERATIONS

### DocumentFlags
Flags associated with a document being pushed or pulled. Passed to a filter function.

| Member | Value | Description |
|--------|-------|-------------|
| `none` | 0 | Default state; no flags set |
| `deleted` | 1 | Indicates a deleted document |
| `accessRemoved` | 2 | Indicates document access has been revoked |

---

## CLASSES

### Database

Private constructor -- use `Database.open()` to instantiate.

**Properties (readonly):**
- `config: DatabaseConfig<Schema>` -- The database configuration
- `logger: Logger` -- Logger instance
- `name: string` -- Database name

**Accessors (getters):**
- `get collectionNames: readonly Extract<keyof Schema, string>[]`
- `get collections: { readonly [K in string]: Collection<Schema[K]> }`
- `get defaultCollection: Collection`
- `get isOpen: boolean`

**Instance Methods:**
- `[dispose](): void`
- `changeEncryptionKey(password: string | undefined, exceptProperties?: UnencryptedProperties): Promise<void>`
- `close(): void`
- `closeAndDelete(): Promise<void>`
- `countBlobs(): Promise<number>`
- `createQuery(select: string): Query<Schema>`
- `decrypt(): Promise<void>`
- `getCollection(name: string): Collection`
- `performMaintenance(type: "compact"): Promise<number>`
- `reopen(password?: string): Promise<void>`

**Static Methods:**
- `static debugMode(debug: boolean): void`
- `static delete(name: string): Promise<void>`
- `static open<Schema extends SchemaLike<Schema> = NoSchema>(config: DatabaseConfig<Schema>): Promise<Database<Schema>>`
- `static useIndexedDB(indexedDB: IDBFactory, idbKeyRange: IDBKeyRange constructor object): void`

---

### Collection

**Properties (readonly):**
- `config: CollectionConfig<D>` -- Readonly
- `database: Database` -- Readonly
- `db: Dexie` -- Protected, Readonly
- `name: string` -- Readonly

**Methods:**
- `addChangeListener(callback: CollectionChangeCallback): ListenerToken`
- `addDocumentChangeListener(docID: DocID, callback: DocumentChangeCallback): ListenerToken`
- `count(what?: "deleted" | "docs" | "includeDeleted"): Promise<number>` -- default: 'docs'
- `createDocument(id: DocID | null, body?: D): CBLDocument<D>`
- `delete(doc: CBLDocument<D> | DocumentMeta<D>, onConflict?: ConflictHandler<D>): Promise<boolean>`
- `deletedDocumentIDs(): Promise<DocID[]>`
- `documentIDs(): Promise<DocID[]>`
- `doDelete(doc: DocumentMeta<D>, onConflict?: ConflictHandler<D>): Promise<[RevID, Sequence] | undefined>`
- `eachDocument(callback: (doc: CBLDocument<D>) => boolean): Promise<boolean>`
- `getDocument(id: DocID): Promise<CBLDocument<D> | undefined>`
- `getDocumentExpiration(doc: DocID | CBLDocument<D>): Promise<Date | undefined>`
- `purge(doc: DocID | CBLDocument<D>): Promise<void>`
- `purgeMultiple(docs: readonly (DocID | CBLDocument<D>)[]): Promise<void>`
- `save(doc: CBLDocument<D> | DocumentMeta<D>, onConflict?: ConflictHandler<D>): Promise<boolean>`
- `setDocumentExpiration(doc: DocID | CBLDocument<D>, expiration: number | Date | undefined): Promise<void>`
- `updateMultiple(args: {bestEffort?: boolean; delete?: readonly CBLDocument<D>[]; onConflict?: ConflictHandler<D>; save?: readonly CBLDocument<D>[]}): Promise<void>`

---

### Query

Created via `Database.createQuery()`, not directly constructed.

**Properties (readonly):**
- `columnNames: readonly string[]`
- `database: Database<Schema>`

**Accessors:**
- `get explanation: string`
- `get parameterNames: Set<string>`
- `get/set parameters: Record<string, JSONValue>`

**Methods:**
- `addChangeListener<T extends QueryAliases<T> = JSONObject>(callback: QueryChangeCallback<T>): ListenerToken`
- `execute<T extends QueryAliases<T> = JSONObject>(): Promise<T[]>`
- `execute<T extends QueryAliases<T> = JSONObject>(callback: (doc: T) => void): Promise<boolean>`
- `interrupt(): void`
- `registerUserFunction(name: string, implementation: UserFunction, options?: UserFunctionOptions): void`

---

### Replicator

**Constructor:**
- `constructor(config: ReplicatorConfig): Replicator`

**Properties (readonly):**
- `database: Database` -- The local database being replicated
- `logger: Logger`

**Properties (mutable):**
- `onDocuments?: (collection: Collection, direction: "push" | "pull", documents: DocumentEnded[]) => void`
- `onStatusChange?: (status: ReplicatorStatus) => void`

**Accessors:**
- `get status: ReplicatorStatus`

**Methods:**
- `run(): Promise<void>` -- Starts the replicator; resolves when replication completes
- `stop(): void` -- Stops the replicator

---

### Blob (abstract)

**Constructor:**
- `constructor(digest: string, length?: number, content_type?: string, revpos?: number): Blob`

**Properties (readonly):**
- `digest: string` -- Unique SHA-1 digest of the blob's contents
- `length?: number` -- Byte count of the contents
- `content_type?: string` -- Optional MIME type
- `revpos?: number` -- Used internally by Sync Gateway

**Methods:**
- `getContents(): Promise<Uint8Array>` -- Abstract, returns the blob's data

---

### NewBlob (extends Blob)

**Constructor:**
- `constructor(contents: Uint8Array, content_type?: string): NewBlob`

**Accessors:**
- `get contents: Uint8Array` -- Synchronous accessor for blob data

**Inherited Properties (readonly):**
- `digest: string`
- `length?: number`
- `content_type?: string`
- `revpos?: number`

**Inherited Methods:**
- `getContents(): Promise<Uint8Array>`

---

### ExistingBlob (extends Blob)

No public constructor documented.

**Inherited Properties (readonly):**
- `digest: string`
- `length?: number`
- `content_type?: string`
- `revpos?: number`

**Inherited Methods:**
- `getContents(): Promise<Uint8Array>`

---

### ListenerToken

**Constructor:**
- `constructor(destructor: () => void): ListenerToken`

**Methods:**
- `remove(): void` -- Removes the registered listener
- `[dispose](): void` -- Supports TypeScript `using` keyword

---

### ConflictError (extends Error)

**Constructor:**
- `constructor(what: string, docID: DocID, revID: RevID | undefined, savedRevID: RevID | undefined): ConflictError`

**Properties:**
- `docID: DocID`
- `revID: RevID | undefined`
- `savedRevID: RevID | undefined`

**Inherited:** message, name, cause, stack, stackTraceLimit, captureStackTrace, prepareStackTrace

---

### MultipleConflictsError (extends Error)

**Constructor:**
- `constructor(errors: Map<DocID, Error>): MultipleConflictsError`

**Properties (readonly):**
- `errors: Map<DocID, Error>` -- All errors that occurred

**Inherited:** message, name, cause, stack, stackTraceLimit, captureStackTrace, prepareStackTrace

---

### EncryptionError (extends Error)

**Constructor:**
- `new EncryptionError(message?: string): EncryptionError`
- `new EncryptionError(message?: string, options?: ErrorOptions): EncryptionError`

No custom properties beyond inherited Error.

---

### InterruptedQueryError (extends Error)

**Constructor:**
- `constructor(): InterruptedQueryError`

No custom properties beyond inherited Error.

---

### N1QLParseError (extends Error)

**Constructor:**
- `constructor(message: string): N1QLParseError`
- `constructor(message: string, sourceStart: number, sourceEnd: number): N1QLParseError`

**Properties:**
- `sourceRange?: [number, number]`

**Inherited:** message, name, cause, stack

---

### ReplicatorError (extends Error)

**Constructor:**
- `constructor(message: string, code?: number): ReplicatorError`

**Properties (readonly):**
- `code?: number`

**Inherited:** message, name, cause, stack

---

## INTERFACES

### DatabaseConfig<Schema>

| Property | Type | Required | Readonly |
|----------|------|----------|----------|
| `collections` | `CollectionsConfig<Schema>` | Yes | Yes |
| `name` | `string` | Yes | Yes |
| `password` | `string` | No | No (cleared on open) |
| `version` | `number` | Yes | Yes |

---

### ReplicatorConfig

| Property | Type | Required |
|----------|------|----------|
| `database` | `Database` | Yes |
| `url` | `string` | Yes |
| `collections` | `Record<string, ReplicatorCollectionConfig>` | Yes |
| `credentials` | `Credentials` | No |

---

### ReplicatorCollectionConfig

| Property | Type | Required |
|----------|------|----------|
| `documentIDs` | `readonly DocID[]` | No |
| `pull` | `PullConfig` | No |
| `push` | `PushConfig` | No |
| `resetCheckpoint` | `boolean` | No |

---

### PullConfig

| Property | Type | Required |
|----------|------|----------|
| `channels` | `readonly string[]` | No |
| `conflictResolver` | `PullConflictResolver` | No |
| `continuous` | `boolean` | No |
| `enableAutoPurge` | `boolean` | No (default: true) |
| `filter` | `ReplicationFilter` | No |

---

### PushConfig

| Property | Type | Required |
|----------|------|----------|
| `continuous` | `boolean` | No |
| `filter` | `ReplicationFilter` | No |

---

### CollectionConfig<D>

| Property | Type | Required |
|----------|------|----------|
| `indexes` | `(IndexConfig<D> \| SchemaProperty<D>)[]` | No |

---

### IndexConfig<D>

| Property | Type | Required |
|----------|------|----------|
| `on` | `SchemaProperty<D> \| SchemaProperty<D>[]` | Yes |
| `type` | `IndexType` | No (default: 'value') |
| `unique` | `boolean` | No |

---

### Credentials

| Property | Type | Required |
|----------|------|----------|
| `username` | `string` | Yes |
| `password` | `string` | Yes |

---

### Bloblike

| Property | Type | Required |
|----------|------|----------|
| `@type` | `"blob"` | No |
| `content_type` | `string` | No |
| `digest` | `string` | Yes |
| `length` | `number` | No |
| `revpos` | `number` | No |
| `stub` | `boolean` | No |

---

### DocumentChange

| Property | Type | Required |
|----------|------|----------|
| `id` | `DocID` | Yes |
| `rev` | `RevID` | Yes |
| `sequence` | `Sequence` | Yes |
| `deleted` | `boolean` | No |

---

### DocumentEnded

| Property | Type | Required |
|----------|------|----------|
| `docID` | `DocID` | Yes |
| `deleted` | `boolean` | No |
| `error` | `Error` | No |
| `lostAccess` | `LostAccess` | No |

---

### DocumentMeta<D>

| Property | Type | Required |
|----------|------|----------|
| `body` | `CBLDocument<D>` | Yes |
| `collection` | `Collection<D>` | Yes |
| `id` | `DocID` | Yes |
| `revisionID` | `RevID \| undefined` | Accessor |
| `sequence` | `Sequence \| undefined` | Accessor |

**Methods:**
- `setBody(newBody: D): void`

---

### Revision (extends RevisionInfo)

| Property | Type | Required |
|----------|------|----------|
| `body` | `JSONObject` | Yes |
| `id` | `DocID` | Yes (inherited) |
| `rev` | `RevID` | Yes (inherited) |
| `deleted` | `1` | No (inherited) |

---

### RevisionInfo

| Property | Type | Required |
|----------|------|----------|
| `id` | `DocID` | Yes |
| `rev` | `RevID` | Yes |
| `deleted` | `1` | No |

---

### RemoteRevisionInfo

| Property | Type | Required |
|----------|------|----------|
| `id` | `DocID` | Yes |
| `rev` | `RevID` | Yes |
| `deleted` | `boolean` | Yes |
| `lostAccess` | `LostAccess` | Yes |
| `bodySize` | `number \| null` | Yes |
| `remoteSequence` | `JSONValue` | Yes |
| `knownRevs` | `RevID[]` | No |
| `skip` | `boolean` | No |

---

### ReplicatorStatus

| Property | Type | Required |
|----------|------|----------|
| `status` | `"connecting" \| "busy" \| "idle" \| "stopped"` | No |
| `error` | `Error` | No |
| `pushedRevisions` | `number` | No |
| `pulledRevisions` | `number` | No |

---

## TYPE ALIASES

### Core Document Types
- `CBLDocument<D>: {} & D` -- Document type, D extends CBLDictLike<D>, default CBLDictionary
- `CBLDictionary: { [key: string]: CBLValue }` -- Object in a CBLDocument
- `CBLArray: CBLValue[]` -- Array in a CBLDocument
- `CBLValue: null | boolean | number | string | CBLDictionary | CBLArray | Blob` -- Any value in a CBLDocument

### JSON Types
- `JSONValue: JSONScalar | JSONCollection | null`
- `JSONScalar: boolean | number | string`
- `JSONCollection: JSONObject | JSONArray`
- `JSONObject: { [key: string]: JSONValue }`
- `JSONArray: JSONValue[]`

### Branded ID Types
- `DocID: string & { __brand: "DocID" }` -- Document ID (primary key)
- `RevID: string & { __brand: "RevID" }` -- Revision ID
- `Sequence: number & { __brand: "Sequence" }` -- Chronological sequence, integers starting from 1

### Callback Types
- `CollectionChange: Map<DocID, DocumentChange>` -- Changes to documents in a collection
- `CollectionChangeCallback: (change: CollectionChange) => void`
- `DocumentChangeCallback: (change: DocumentChange) => void`
- `QueryChangeCallback<T extends QueryAliases<T> = JSONObject>: (result: T[]) => void`
- `QueryAliases<T>: { [K in keyof T]: JSONObjectLike<T[K]> } | JSONObject`

### Conflict Handling Types
- `ConflictHandler<D>: (doc: CBLDocument<D>, conflictingDoc?: CBLDocument<D>) => ConflictHandlerResult`
- `ConflictHandlerResult: "replace" | "revert" | "fail"`
- `PullConflictResolver: (local: CBLDocument | null, remote: CBLDocument | null) => Promise<CBLDocument | null>`

### Replication Types
- `ReplicationFilter: (doc: CBLDocument, flags: DocumentFlags) => boolean`
- `LostAccess: "revoked" | "removed"`

### Configuration Types
- `CollectionsConfig<Schema>: { readonly [K in SchemaKeys<Schema>]: CollectionConfig<Schema[K]> }`
- `UnencryptedProperties: Record<string, Set<string> | string[]>` -- Collection name -> property names to leave unencrypted

### Index Types
- `IndexType: typeof ValueIndex | typeof ArrayIndex`

### Query Types
- `UserFunction: (...args: CompiledExpr[]) => Value`
- `UserFunctionOptions: { maximumArgs?: number; minimumArgs?: number; nondeterministic?: boolean }`

---

## VARIABLES (Constants)

- `APIVersion: 1` -- API version constant
- `Version: string` -- SDK version string
- `DefaultCollectionName: "_default"` -- Default collection name
- `LogCategory: "CouchbaseLite"` -- Root log category name
- `ValueIndex: "value"` -- Identifies a value index in IndexConfig
- `ArrayIndex: "array"` -- Identifies an array index in IndexConfig

---

## FUNCTIONS

- `DocID(id: string): DocID` -- Creates a branded DocID from a string
- `meta<D extends CBLDictLike<D> = CBLDictionary>(doc: CBLDocument<D>): DocumentMeta<D>` -- Access document metadata (ID, revisionID, sequence, etc.)
- `LastWriteWins<D extends CBLDictLike<D> = CBLDictionary>(_doc: CBLDocument<D>, _conflictingDoc?: CBLDocument<D>): ConflictHandlerResult` -- ConflictHandler that always saves current doc
- `MostWritesWins<D extends CBLDictLike<D> = CBLDictionary>(doc: CBLDocument<D>, conflictingDoc?: CBLDocument<D>): ConflictHandlerResult` -- ConflictHandler that saves whichever doc has more edits
- `RegisterUserFunction(name: string, implementation: UserFunction, options?: UserFunctionOptions): void` -- Registers a custom N1QL function

---

## KEY ARCHITECTURAL NOTES

1. **No MutableDocument/Document classes** -- Unlike other CBL platforms, there is no separate Document/MutableDocument class. Documents are plain JS objects typed as `CBLDocument<D>`. Metadata is accessed via the standalone `meta()` function.

2. **IndexedDB-based** -- The JS SDK uses IndexedDB (via Dexie) for storage, not the C SDK's LiteCore.

3. **Pure JavaScript replicator** -- Uses BLIP protocol over WebSockets, implemented in JS (not wrapping C code).

4. **Branded types** -- DocID, RevID, and Sequence use TypeScript branded types for type safety.

5. **Schema support** -- Generic schema types allow typed collections and documents.

6. **Encryption** -- Supports database-level encryption with `changeEncryptionKey()` and `decrypt()`.

7. **N1QL query support** -- Includes N1QL/SQL++ parser (via ohm-js) with custom user function registration.

8. **Collection-centric** -- All document operations happen through Collection, not Database directly.

9. **Async-first** -- Most operations return Promises (getDocument, save, delete, etc.).

10. **Conflict handling** -- Uses callback-based conflict handlers (`ConflictHandler`, `PullConflictResolver`) rather than the resolver pattern used in other CBL SDKs.
