# Couchbase Lite JavaScript SDK - Complete API Surface Research

## Summary

There are **two distinct JavaScript SDKs** for Couchbase Lite:

1. **`@couchbase/lite-js`** (official, v1.0, Nov 2025) - For web browsers, uses IndexedDB. Published on Couchbase private npm registry.
2. **`Couchbase-Ecosystem/cblite-js`** (community/ecosystem) - For React Native/Capacitor/Cordova, uses native bridge. On GitHub.

The official `@couchbase/lite-js` is the **browser-focused** SDK and has a **significantly different API** from the `cblite-js` ecosystem package. Below is the complete API surface for both.

---

## OFFICIAL SDK: `@couchbase/lite-js` (v1.0)

**Package:** `@couchbase/lite-js` (private registry: `https://proget.sc.couchbase.com/npm/cbl-npm/`)
**Platform:** Web browsers (uses IndexedDB)
**Source:** Not publicly available on GitHub

### Database

| Member | Signature | Notes |
|--------|-----------|-------|
| `Database.open()` | `static open(config: DatabaseConfig): Promise<Database>` | Factory method |
| `close()` | `close(): Promise<void>` | |
| `Database.deleteDatabase()` | `static deleteDatabase(name: string): Promise<void>` | |
| `performMaintenance()` | `performMaintenance(op: 'compact' \| 'reindex' \| 'integrityCheck'): Promise<void>` | |
| `name` | `readonly name: string` | |
| `collections` | `readonly collections: CollectionMap` | Access via `db.collections.collectionName` or `db.collections['scope.collection']` |
| `collectionNames` | `readonly collectionNames: string[]` | |
| `createQuery()` | `createQuery(sqlpp: string): Query` | SQL++ |

### DatabaseConfig

```typescript
interface DatabaseConfig {
  name: string;
  version: number;
  collections: {
    [collectionName: string]: {
      indexes?: string[];  // property names to index
    }
  };
  password?: string;  // encryption key
}
```

**Key constraint:** Collections and indexes must be declared at open time. Cannot be created/deleted while database is open. Increment `version` to modify.

### Collection

| Member | Signature | Notes |
|--------|-----------|-------|
| `save()` | `save(document: object): Promise<void>` | |
| `createDocument()` | `createDocument(data: object): Document` | Factory |
| `getDocument()` | `getDocument(docId: string): Promise<Document \| undefined>` | |
| `get()` | `get(docId: string): Promise<Document>` | Alias |
| `delete()` | `delete(document: Document): Promise<void>` | |
| `purge()` | `purge(docId: string): Promise<void>` | No tombstone |
| `count()` | `count(): Promise<number>` | |
| `updateMultiple()` | `updateMultiple(config): Promise<void>` | Batch with conflict handling |
| `setDocumentExpiration()` | `setDocumentExpiration(doc, time: Date \| number): Promise<void>` | |
| `getDocumentExpiration()` | `getDocumentExpiration(doc): Promise<Date \| undefined>` | |
| `addChangeListener()` | `addChangeListener(callback): ListenerToken` | |
| `removeChangeListener()` | `removeChangeListener(token): void` | |
| `addDocumentChangeListener()` | `addDocumentChangeListener(docId, callback): ListenerToken` | |
| `removeDocumentChangeListener()` | `removeDocumentChangeListener(token): void` | |

### Document / MutableDocument

Documents are plain JavaScript objects. Access via standard property access, `JSON.stringify()`, `JSON.parse()`.

### Blob

| Member | Signature | Notes |
|--------|-----------|-------|
| `new NewBlob()` | `new NewBlob(buffer: Uint8Array, contentType: string)` | |
| `Blob.fromJSON()` | Blob alias is `CBLBlob` | Avoid name clash with browser Blob |
| `getContents()` | `getContents(): Promise<Uint8Array>` | |
| `contentType` | `string` | MIME type |
| `content_type` | `string` | Alias |
| `length` | `number` | Bytes |
| `digest` | `string` | SHA-1 hash |

### Query

| Member | Signature | Notes |
|--------|-----------|-------|
| `execute()` | `execute(): Promise<T[]>` | Returns all results |
| `execute()` | `execute(callback: (row: T) => void): Promise<void>` | Streaming |
| `execute<T>()` | Generic typing | TypeScript support |
| `columnNames` | `readonly columnNames: string[]` | |
| `parameters` | `parameters: Record<string, any>` | Named params with `$` prefix |
| `addChangeListener<T>()` | `addChangeListener<T>(callback: (results: T[]) => void): ListenerToken` | Live query |
| `interrupt()` | `interrupt(): void` | Stop execution |

Errors: `N1QLParseError`, `InterruptedQueryError`

### Replicator

| Member | Signature | Notes |
|--------|-----------|-------|
| `new Replicator()` | `new Replicator(config: ReplicatorConfig)` | |
| `run()` | `run(): Promise<void>` | Start |
| `stop()` | `stop(): Promise<void>` | |
| `start()` | `start(): Promise<void>` | Alternative |
| `status` | `readonly status: ReplicatorStatus` | |
| `onStatusChange` | `onStatusChange: (status) => void` | Listener |
| `onDocuments` | `onDocuments: (collection, direction, documents) => void` | Doc listener |

### ReplicatorConfig

```typescript
interface ReplicatorConfig {
  database: Database;
  url: string;  // wss:// or ws://
  collections: {
    [collectionName: string]: {
      pull?: { filter?: (doc, flags) => boolean; conflictResolver?: PullConflictResolver };
      push?: { filter?: (doc, flags) => boolean };
    }
  };
  credentials?: { username: string; password: string };
  continuous?: boolean;
  replicatorType?: 'pushAndPull' | 'pull' | 'push';
}
```

### ReplicatorStatus

Activity states: `connecting`, `busy`, `idle`, `stopped`

Properties: `status` (string), `pulledRevisions` (number), `pushedRevisions` (number), `error` (object)

### Conflict Resolution

```typescript
type PullConflictResolver = (local: Document, remote: Document) => Document | null;
```

Save conflict handler returns: `'replace'`, `'revert'`, `'fail'`, or a merged document object.

---

## ECOSYSTEM SDK: `Couchbase-Ecosystem/cblite-js`

**Repo:** `https://github.com/Couchbase-Ecosystem/cblite-js`
**Platform:** React Native, Capacitor, Cordova (native bridge)
**Source:** `/tmp/cblite-js-inspect/cblite/`

### Database

| Member | Signature | Notes |
|--------|-----------|-------|
| `constructor()` | `new Database(name: string, config?: DatabaseConfiguration, uniqueName?: string)` | |
| `open()` | `open(): Promise<string>` | Returns unique DB name |
| `close()` | `close(): Promise<void>` | |
| `deleteDatabase()` | `deleteDatabase(): Promise<void>` | Instance |
| `Database.deleteDatabase()` | `static deleteDatabase(name: string, directory: string): Promise<void>` | Static |
| `Database.exists()` | `static exists(name: string, directory: string): Promise<boolean>` | |
| `getPath()` | `getPath(): Promise<string>` | |
| `getName()` | `getName(): string` | |
| `getUniqueName()` | `getUniqueName(): string` | |
| `getConfig()` | `getConfig(): DatabaseConfiguration` | |
| `copy()` | `copy(path: string, name: string, config: DatabaseConfiguration): Promise<void>` | |
| `changeEncryptionKey()` | `changeEncryptionKey(newKey: string \| null): Promise<void>` | |
| `performMaintenance()` | `performMaintenance(type: MaintenanceType): Promise<void>` | |
| `compact()` | `compact(): Promise<void>` | Deprecated |
| `inBatch()` | `inBatch(fn: () => void): Promise<void>` | TODO/unfinished |
| `setLogLevel()` | `setLogLevel(domain: LogDomain, level: LogLevel): Promise<void>` | Instance |
| `Database.setLogLevel()` | `static setLogLevel(domain: LogDomain, level: LogLevel): Promise<void>` | Static |
| `log` | `log: DatabaseLogging` | |
| **Scope/Collection** | | |
| `defaultScope()` | `defaultScope(): Promise<Scope>` | |
| `scope()` | `scope(name: string): Promise<Scope \| undefined>` | |
| `scopes()` | `scopes(): Promise<Scope[]>` | |
| `defaultCollection()` | `defaultCollection(): Promise<Collection>` | |
| `collection()` | `collection(name: string, scope?: Scope \| string): Promise<Collection>` | Overloaded |
| `collections()` | `collections(scope?: Scope \| string): Promise<Collection[]>` | Overloaded |
| `createCollection()` | `createCollection(name: string, scope?: Scope \| string): Promise<Collection>` | Overloaded |
| `deleteCollection()` | `deleteCollection(collection: Collection \| string, scopeName?: string): Promise<void>` | Overloaded |
| `createQuery()` | `createQuery(queryString: string): Query` | |
| **Deprecated** | | |
| `save()` | Deprecated: use Collection.save | |
| `getDocument()` | Deprecated: use Collection.document | |
| `deleteDocument()` | Deprecated: use Collection.deleteDocument | |
| `purgeDocument()` | Deprecated: use Collection.purge | |
| `getCount()` | Deprecated: use Collection.count | |
| `createIndex()` | Deprecated: use Collection.createIndex | |
| `getIndexes()` | Deprecated: use Collection.indexes | |
| `deleteIndex()` | Deprecated: use Collection.deleteIndex | |

### DatabaseConfiguration

| Member | Signature |
|--------|-----------|
| `constructor()` | `new DatabaseConfiguration()` / `(config: DatabaseConfiguration)` / `(directory: string, encryptionKey: string)` |
| `getDirectory()` | `getDirectory(): string` |
| `setDirectory()` | `setDirectory(dir: string): DatabaseConfiguration` |
| `getEncryptionKey()` | `getEncryptionKey(): string` |
| `setEncryptionKey()` | `setEncryptionKey(key: string): DatabaseConfiguration` |
| `directory` | `string` (public) |
| `encryptionKey` | `string` (public) |

### Enums: MaintenanceType, LogDomain, LogLevel

```typescript
enum MaintenanceType { COMPACT=0, REINDEX=1, INTEGRITY_CHECK=2, OPTIMIZE=3, FULL_OPTIMIZE=4 }
enum LogDomain { ALL, DATABASE, NETWORK, QUERY, REPLICATOR }
enum LogLevel { DEBUG=0, VERBOSE=1, INFO=2, WARNING=3, ERROR=4, NONE=5 }
```

### DatabaseLogging

| Member | Signature |
|--------|-----------|
| `setFileConfig()` | `setFileConfig(config: DatabaseFileLoggingConfiguration): Promise<void>` |

```typescript
interface DatabaseFileLoggingConfiguration {
  level: number; directory: string; maxRotateCount?: number; maxSize?: number; usePlaintext?: boolean;
}
```

### Scope

| Member | Signature |
|--------|-----------|
| `name` | `string` |
| `database` | `Database` |
| `collections()` | `collections(): Promise<Collection[]>` |
| `collection()` | `collection(name: string): Promise<Collection \| null>` |

### Collection

| Member | Signature |
|--------|-----------|
| `name` | `string` |
| `scope` | `Scope` |
| `database` | `Database` |
| `fullName()` | `fullName(): Promise<string>` | Returns "scope.collection" |
| **Document Operations** | |
| `save()` | `save(doc: MutableDocument, concurrencyControl?: ConcurrencyControl): Promise<void>` |
| `document()` | `document(id: string): Promise<Document \| undefined>` |
| `getDocument()` | `getDocument(id: string): Promise<Document \| undefined>` | Alias |
| `deleteDocument()` | `deleteDocument(doc: Document, concurrencyControl?: ConcurrencyControl): Promise<void>` |
| `purge()` | `purge(doc: Document): Promise<void>` |
| `purgeById()` | `purgeById(docId: string): Promise<void>` |
| `count()` | `count(): Promise<{ count: number }>` |
| **Expiration** | |
| `setDocumentExpiration()` | `setDocumentExpiration(id: string, expiration: Date \| null): Promise<void>` |
| `getDocumentExpiration()` | `getDocumentExpiration(id: string): Promise<Date \| null>` |
| **Indexes** | |
| `createIndex()` | `createIndex(indexName: string, index: AbstractIndex): Promise<void>` |
| `deleteIndex()` | `deleteIndex(indexName: string): Promise<void>` |
| `indexes()` | `indexes(): Promise<string[]>` |
| **Change Listeners** | |
| `addChangeListener()` | `addChangeListener(listener: CollectionChangeListener): Promise<string>` |
| `removeChangeListener()` | `removeChangeListener(token: string): Promise<void>` |
| `addDocumentChangeListener()` | `addDocumentChangeListener(docId: string, listener: DocumentChangeListener): Promise<string>` |
| `removeDocumentChangeListener()` | `removeDocumentChangeListener(token: string): Promise<void>` |
| **Serialization** | |
| `toJson()` | `toJson(): CollectionJson` |

### Document (read-only)

| Member | Signature |
|--------|-----------|
| `constructor()` | `new Document(id?: string, sequenceNo?: number, revisionID?: string, collection?: Collection, data?: Dictionary)` |
| `getId()` | `getId(): string` |
| `getRevisionID()` | `getRevisionID(): string` |
| `getSequence()` | `getSequence(): number` |
| `getCollection()` | `getCollection(): Collection \| null` |
| `getData()` | `getData(): Dictionary` |
| `toDictionary()` | `toDictionary(): Dictionary` |
| `toJsonString()` | `toJsonString(): string` |
| `count()` | `count(): number` | Number of properties |
| `getKeys()` | `getKeys(): string[]` |
| **Typed Getters** | |
| `getString()` | `getString(key: string): string \| null` |
| `getInt()` | `getInt(key: string): number \| null` |
| `getLong()` | `getLong(key: string): number \| null` |
| `getFloat()` | `getFloat(key: string): number \| null` |
| `getDouble()` | `getDouble(key: string): number \| null` |
| `getBoolean()` | `getBoolean(key: string): boolean \| null` |
| `getDate()` | `getDate(key: string): Date \| null` |
| `getArray()` | `getArray(key: string): [] \| null` |
| `getDictionary()` | `getDictionary(key: string): Dictionary \| null` |
| `getBlob()` | `getBlob(key: string): Promise<Blob \| null>` | Async! |
| `getBlobContent()` | `getBlobContent(key: string): Promise<ArrayBuffer>` |
| `getValue()` | `getValue(key: string): any` | Deprecated |

### MutableDocument (extends Document)

| Member | Signature |
|--------|-----------|
| `constructor()` | `new MutableDocument()` / `(id)` / `(id, data)` / `(id, seq, data)` / `(id, seq, revId, data, collection)` |
| `MutableDocument.fromDocument()` | `static fromDocument(doc: Document): MutableDocument` |
| `MutableDocument.fromJSON()` | `static fromJSON(id: string, json: string): MutableDocument` |
| **Typed Setters** (all return `MutableDocument` for chaining) | |
| `setString()` | `setString(key: string, value: string \| null): MutableDocument` |
| `setInt()` | `setInt(key: string, value: number): MutableDocument` |
| `setLong()` | `setLong(key: string, value: number): MutableDocument` |
| `setFloat()` | `setFloat(key: string, value: number): MutableDocument` |
| `setDouble()` | `setDouble(key: string, value: number): MutableDocument` |
| `setNumber()` | `setNumber(key: string, value: number): MutableDocument` |
| `setBoolean()` | `setBoolean(key: string, value: boolean): MutableDocument` |
| `setDate()` | `setDate(key: string, value: Date \| null): MutableDocument` |
| `setArray()` | `setArray<T>(key: string, value: T[]): MutableDocument` |
| `setDictionary()` | `setDictionary(key: string, value: Dictionary \| null): MutableDocument` |
| `setBlob()` | `setBlob(key: string, value: Blob \| null): MutableDocument` |
| `setValue()` | `setValue<T>(key: string, value: T): MutableDocument` |
| `setData()` | `setData(data: Dictionary): MutableDocument` |
| `remove()` | `remove(key: string): MutableDocument` | Supports dot-notation |
| **Internal** | |
| `setId()` | `setId(id: string): void` |
| `setRevisionID()` | `setRevisionID(revId: string): void` |
| `setSequence()` | `setSequence(seq: number): void` |
| `setCollection()` | `setCollection(col: Collection): void` |
| `blobsToJsonString()` | `blobsToJsonString(): string` |

### Blob

| Member | Signature |
|--------|-----------|
| `constructor()` | `new Blob(contentType: string, data: Uint8Array \| ArrayBuffer)` |
| `Blob.fromJSON()` | `static fromJSON(jsonString: string): Blob` |
| `getBytes()` | `getBytes(): Uint8Array` |
| `getContentType()` | `getContentType(): string` |
| `getDigest()` | `getDigest(): string` |
| `getLength()` | `getLength(): number` |
| `toDictionary()` | `toDictionary(): { contentType: string, data: number[] }` |
| `digest` | `string` (public) |
| `length` | `number` (public) |
| `bytes` | `ArrayBuffer` (public) |

### Query

| Member | Signature |
|--------|-----------|
| `constructor()` | `new Query(queryString: string, database: Database)` |
| `parameters` | `Parameters` |
| `execute()` | `execute(): Promise<ResultSet>` |
| `explain()` | `explain(): Promise<string>` |
| `addChangeListener()` | `addChangeListener(listener: QueryChangeListener): Promise<string>` |
| `removeChangeListener()` | `removeChangeListener(token: string): Promise<void>` |
| `addParameter()` | `addParameter(parameters: Parameters): void` |
| `getParameters()` | `getParameters(): Parameters` |
| `getDatabase()` | `getDatabase(): Database` |
| `setDatabase()` | `setDatabase(db: Database): void` |
| `toString()` | `toString(): string` |

### Parameters

| Member | Signature |
|--------|-----------|
| `setValue()` | `setValue(name: string, value: any): void` |
| `setString()` | `setString(name: string, value: string): void` |
| `setBoolean()` | `setBoolean(name: string, value: boolean): void` |
| `setFloat()` | `setFloat(name: string, value: number): void` |
| `setDouble()` | `setDouble(name: string, value: number): void` |
| `setLong()` | `setLong(name: string, value: number): void` |
| `setInt()` | `setInt(name: string, value: number): void` |
| `setDate()` | `setDate(name: string, value: Date): void` |
| `remove()` | `remove(name: string): void` |
| `get()` | `get(): Dictionary` |

### Result Types

```typescript
type Result = { [key: string]: any };
type ResultSet = Result[];
```

### Replicator

| Member | Signature |
|--------|-----------|
| `Replicator.create()` | `static create(config: ReplicatorConfiguration): Promise<Replicator>` | Factory |
| `start()` | `start(reset?: boolean): Promise<void>` |
| `stop()` | `stop(): Promise<void>` |
| `cleanup()` | `cleanup(): Promise<void>` |
| `getId()` | `getId(): string \| undefined` |
| `getConfiguration()` | `getConfiguration(): ReplicatorConfiguration` |
| `getStatus()` | `getStatus(): Promise<ReplicatorStatus>` |
| `getPendingDocumentIds()` | `getPendingDocumentIds(collection: Collection): Promise<{ pendingDocumentIds: string[] }>` |
| `isDocumentPending()` | `isDocumentPending(docId: string, collection: Collection): Promise<{ isPending: boolean }>` |
| `addChangeListener()` | `addChangeListener(listener: ReplicatorChangeListener): Promise<string>` |
| `addDocumentChangeListener()` | `addDocumentChangeListener(listener: ReplicatorDocumentChangeListener): Promise<string>` |
| `removeChangeListener()` | `removeChangeListener(token: string): Promise<void>` |

### ReplicatorConfiguration

| Member | Signature |
|--------|-----------|
| `constructor()` | `new ReplicatorConfiguration(target: Endpoint)` |
| `addCollection()` | `addCollection(collection: Collection, config?: CollectionConfig): void` |
| `addCollections()` | `addCollections(collections: Collection[], config?: CollectionConfig): void` |
| `removeCollection()` | `removeCollection(collection: Collection): void` |
| `removeCollections()` | `removeCollections(collections: Collection[]): void` |
| `getCollections()` | `getCollections(): Collection[]` |
| `getCollectionConfig()` | `getCollectionConfig(collection: Collection): CollectionConfig \| null` |
| Getters/Setters for: | `continuous`, `replicatorType`, `authenticator`, `pinnedServerCertificate`, `headers`, `heartbeat`, `maxAttempts`, `maxAttemptWaitTime`, `allowReplicatingInBackground`, `acceptOnlySelfSignedCerts`, `autoPurgeEnabled`, `acceptParentDomainCookies` |
| `clone()` | `clone(): ReplicatorConfiguration` |
| `toJson()` | `toJson(): any` |

```typescript
enum ReplicatorType { PUSH_AND_PULL, PUSH, PULL }
```

### CollectionConfig

| Member | Signature |
|--------|-----------|
| `constructor()` | `new CollectionConfig(channels?: string[], documentIds?: string[])` |
| `setChannels()` | `setChannels(channels: string[]): void` |
| `setDocumentIDs()` | `setDocumentIDs(ids: string[]): void` |
| `setPushFilter()` | `setPushFilter(filter: ReplicationFilter): void` |
| `setPullFilter()` | `setPullFilter(filter: ReplicationFilter): void` |
| `getPushFilter()` | `getPushFilter(): string \| undefined` |
| `getPullFilter()` | `getPullFilter(): string \| undefined` |

```typescript
type ReplicationFilter = (document: Document, flags: ReplicatedDocumentFlag[]) => boolean;
```

### ReplicatorStatus

| Member | Signature |
|--------|-----------|
| `constructor()` | `new ReplicatorStatus(level: ReplicatorActivityLevel, progress: ReplicatorProgress, error?: string)` |
| `getActivityLevel()` | `getActivityLevel(): ReplicatorActivityLevel` |
| `getProgress()` | `getProgress(): ReplicatorProgress` |
| `getError()` | `getError(): string \| undefined` |
| `copy()` | `copy(): ReplicatorStatus` |

```typescript
enum ReplicatorActivityLevel { STOPPED=0, OFFLINE=1, CONNECTING=2, IDLE=3, BUSY=4 }
```

### ReplicatorProgress

| Member | Signature |
|--------|-----------|
| `getCompleted()` | `getCompleted(): number` |
| `getTotal()` | `getTotal(): number` |
| `copy()` | `copy(): ReplicatorProgress` |

### Authentication

| Class | Constructor | Methods |
|-------|------------|---------|
| `BasicAuthenticator` | `new BasicAuthenticator(username: string, password: string)` | `authenticate(options)`, `getType(): 'basic'`, `toJson()` |
| `SessionAuthenticator` | `new SessionAuthenticator(sessionID: string, cookieName?: string)` | `authenticate(options)`, `getSessionID()`, `getCookieName()`, `getType(): 'session'`, `toJson()` |

### Endpoint

| Class | Constructor |
|-------|------------|
| `URLEndpoint` | `new URLEndpoint(url: string)` |

### URLEndpointListener

| Member | Signature |
|--------|-----------|
| `URLEndpointListener.create()` | `static create(args: URLEndpointListenerCreateArgs): Promise<URLEndpointListener>` |
| `start()` | `start(): Promise<void>` |
| `stop()` | `stop(): Promise<void>` |
| `getId()` | `getId(): string \| undefined` |
| `getCollections()` | `getCollections(): CollectionJson[]` |
| `getPort()` | `getPort(): number` |
| `getNetworkInterface()` | `getNetworkInterface(): string \| undefined` |
| `getDisableTLS()` | `getDisableTLS(): boolean` |
| `getEnableDeltaSync()` | `getEnableDeltaSync(): boolean` |
| `getStatus()` | `getStatus(): Promise<URLEndpointListenerStatus>` |
| `URLEndpointListener.deleteIdentity()` | `static deleteIdentity(args: URLEndpointListenerTLSIdentityArgs): Promise<void>` |

### Index Classes

| Class | Key Members |
|-------|-------------|
| `AbstractIndex` | Abstract: `type()`, `language()`, `ignoreAccents()`, `items()`, `toJson()` |
| `ValueIndex` | `new ValueIndex(...items: ValueIndexItem[])` |
| `ValueIndexItem` | `static property(prop: string)`, `static expression(expr: Expression)` |
| `FullTextIndex` | `new FullTextIndex(...items: FullTextIndexItem[])`, `setLanguage(lang)`, `setIgnoreAccents(bool)` |
| `FullTextIndexItem` | `static property(prop: string)` |
| `IndexBuilder` | `static valueIndex(...items)`, `static fullTextIndex(...items)` |

```typescript
enum IndexType { Value=0, FullText=1, Geo=2 }
```

### Expression (Query Builder)

| Member | Type | Signature |
|--------|------|-----------|
| **Static Factory** | | |
| `Expression.value()` | static | `(value: any): Expression` |
| `Expression.string()` | static | `(value: string): Expression` |
| `Expression.number()` | static | `(value: number): Expression` |
| `Expression.intValue()` | static | `(value: number): Expression` |
| `Expression.longValue()` | static | `(value: number): Expression` |
| `Expression.floatValue()` | static | `(value: number): Expression` |
| `Expression.doubleValue()` | static | `(value: number): Expression` |
| `Expression.booleanValue()` | static | `(value: boolean): Expression` |
| `Expression.date()` | static | `(value: Date): Expression` |
| `Expression.all()` | static | `(): Expression` |
| `Expression.property()` | static | `(prop: string): PropertyExpression` |
| `Expression.parameter()` | static | `(name: string): Expression` |
| `Expression.negated()` | static | `(expr: Expression): Expression` |
| `Expression.not()` | static | `(expr: Expression): Expression` |
| **Instance (chainable)** | | |
| `multiply()` | instance | `(expr): Expression` |
| `divide()` | instance | `(expr): Expression` |
| `modulo()` | instance | `(expr): Expression` |
| `add()` | instance | `(expr): Expression` |
| `subtract()` | instance | `(expr): Expression` |
| `lessThan()` | instance | `(expr): Expression` |
| `lessThanOrEqualTo()` | instance | `(expr): Expression` |
| `greaterThan()` | instance | `(expr): Expression` |
| `greaterThanOrEqualTo()` | instance | `(expr): Expression` |
| `equalTo()` | instance | `(expr): Expression` |
| `notEqualTo()` | instance | `(expr): Expression` |
| `and()` | instance | `(expr): Expression` |
| `or()` | instance | `(expr): Expression` |
| `like()` | instance | `(expr): Expression` |
| `regex()` | instance | `(expr): Expression` |
| `is()` | instance | `(expr): Expression` |
| `isNot()` | instance | `(expr): Expression` |
| `between()` | instance | `(e1, e2): Expression` |
| `isNullOrMissing()` | instance | `(): Expression` |
| `notNullOrMissing()` | instance | `(): Expression` |
| `collate()` | instance | `(collation: Collation): Expression` |
| `in()` | instance | `(...exprs: Expression[]): Expression` |

### PropertyExpression (extends Expression)

| Member | Signature |
|--------|-----------|
| `from()` | `from(alias: string): PropertyExpression` |
| `PropertyExpression.allFrom()` | `static allFrom(from: string): PropertyExpression` |
| `getColumnName()` | `getColumnName(): string` |

### FullTextExpression

| Member | Signature |
|--------|-----------|
| `FullTextExpression.index()` | `static index(name: string): FullTextExpression` |
| `match()` | `match(query: string): Expression` |

### Meta

| Property | Type |
|----------|------|
| `Meta.id` | `MetaExpression` |
| `Meta.sequence` | `MetaExpression` |
| `Meta.deleted` | `MetaExpression` |
| `Meta.expiration` | `MetaExpression` |

### MetaExpression (extends Expression)

| Member | Signature |
|--------|-----------|
| `from()` | `from(alias: string): MetaExpression` |
| `getColumnName()` | `getColumnName(): string` |

### Ordering

| Member | Signature |
|--------|-----------|
| `Ordering.property()` | `static property(prop: string): SortOrder` |
| `Ordering.expression()` | `static expression(expr: Expression): SortOrder` |

### SortOrder (extends Ordering)

| Member | Signature |
|--------|-----------|
| `ascending()` | `ascending(): SortOrder` |
| `descending()` | `descending(): SortOrder` |

### Collation

| Class | Methods |
|-------|---------|
| `Collation` | `static ascii()`, `static unicode()` |
| `CollationASCII` | `ignoreCase(bool): CollationASCII` |
| `CollationUnicode` | `ignoreCase(bool)`, `ignoreAccents(bool)`, `locale(string)` |

### Other Types

```typescript
enum ConcurrencyControl { LAST_WRITE_WINS=0, FAIL_ON_CONFLICT=1 }
enum ReplicatedDocumentFlag { DELETED='DELETED', ACCESS_REMOVED='ACCESS_REMOVED' }

type CollectionChangeListener = (change: CollectionChange) => void;
type DocumentChangeListener = (change: DocumentChange) => void;
type QueryChangeListener = (change: QueryChange) => void;
type ReplicatorChangeListener = (change: ReplicatorStatusChange) => void;
type ReplicatorDocumentChangeListener = (change: DocumentReplicationRepresentation) => void;

interface CollectionChange { documentIDs: string[]; collection: Collection; }
interface DocumentChange { documentId: string; collection: Collection; database: Database; }
interface QueryChange { error: string; query: Query; results: ResultSet; }
interface ReplicatorStatusChange { status: ReplicatorStatus; }

interface ListenerHandle { remove: () => Promise<void>; }

class CouchbaseLiteException extends Error { message: string; domain: string; code: number; }
class FileSystem { getDefaultPath(): Promise<string>; getFilesInDirectory(path: string): Promise<{files: string[]}>; }
class VariableExpression extends Expression { getName(): string; }
class DocumentReplication { getIsPush(): boolean; getDocuments(): ReplicatedDocument[]; }
class ReplicatedDocument { getId(): string; getFlags(): ReplicatedDocumentFlag[]; getError(): string | undefined; }
```

---

## KEY DIFFERENCES BETWEEN THE TWO SDKs

| Aspect | `@couchbase/lite-js` (official web) | `cblite-js` (ecosystem/RN) |
|--------|-------------------------------------|---------------------------|
| Platform | Web browsers (IndexedDB) | React Native, Capacitor, Cordova |
| Collection creation | Declarative in DatabaseConfig at open time | Dynamic via `database.createCollection()` |
| Index creation | Declarative in DatabaseConfig (property names) | Imperative via `collection.createIndex()` with AbstractIndex objects |
| Documents | Plain JS objects | Typed Document/MutableDocument classes with getters/setters |
| Replicator creation | `new Replicator(config)` | `Replicator.create(config)` (async factory) |
| Query builder | SQL++ strings only | SQL++ strings + Expression builder API |
| Status listening | `replicator.onStatusChange = fn` | `replicator.addChangeListener(fn)` returning token |
| Blob creation | `new NewBlob(buffer, contentType)` | `new Blob(contentType, data)` (param order reversed!) |
| Save with conflict | `updateMultiple()` with conflict handler | `save(doc, ConcurrencyControl)` |
| Scopes | Declared in `collections['scope.name']` format | Dynamic `database.scope()`, `database.scopes()` |
| URLEndpointListener | Not available (web) | Available for P2P sync |
