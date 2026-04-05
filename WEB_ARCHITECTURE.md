# Web Platform Architecture

This document describes the architectural changes made to the `cbl` package to
support a web platform backend, and justifies each change for upstream review.

## Motivation

The `cbl` package's `AsyncDatabase` and `AsyncReplicator` APIs are platform-
agnostic by design, but all async implementations are hard-wired to FFI/isolate
internals (`WorkerDatabase`, `ProxyReplicator`). Adding web support without
modifying `cbl` would require duplicating those public APIs in a separate
package — creating divergence and a confusing user experience.

The goal is to make `cbl`'s async layer pluggable so that `cbl_web` can register
its own JS-backed implementations, while the native behavior remains identical.

---

## Changes to `package:cbl`

### 1. Backend registry (`lib/src/support/backend.dart`)

**What:** Introduces `AsyncDatabaseBackend`, `AsyncReplicatorBackend`, and
`CblBackend` — a simple static registry.

**Why:** `AsyncDatabase.openAsync` and `AsyncReplicator.create` previously
imported `proxy_database.dart` and `proxy_replicator.dart` directly. These
files pull in `dart:ffi`, which does not compile on web. Routing through a
registry breaks this hard dependency and makes the async layer platform-
agnostic.

**Native behavior unchanged:** `CblBackend` defaults to
`backend_default.dart`, which delegates to the same `WorkerDatabase` and
`ProxyReplicator` as before. The conditional import
(`backend_default.dart if (dart.library.js_interop) backend_web_stub.dart`)
ensures the default stubs are only used when no backend has been registered.

**`CblBackend` is exported from `lib/cbl.dart`** so that backend packages like
`cbl_web` can register themselves without needing a separate import. This is the
only addition to the public API surface.

**Files:**
- `lib/src/support/backend.dart` — registry interfaces + `CblBackend`
- `lib/src/support/backend_default.dart` — native default (WorkerDatabase / ProxyReplicator)
- `lib/src/support/backend_web_stub.dart` — web stub (throws until web backend is registered)
- `lib/cbl_backend.dart` — deeper exports for backend implementors: `DelegateDocument`, `DocumentDelegate`, `NewDocumentDelegate`, `DocumentMContext` (not for end-user application code)
- `lib/cbl.dart` — adds `show AsyncDatabaseBackend, AsyncReplicatorBackend, CblBackend`

---

### 2. Decouple `DocumentDelegate` from Fleece/MRoot (`lib/src/document/`)

**What:** Replaces `createMRoot()` on `DocumentDelegate` with two methods:

```dart
// Before
MRoot createMRoot(DelegateDocument document, {required bool isMutable});

// After
Dictionary createProperties(DelegateDocument document, {required bool isMutable});
FutureOr<Object> encodeProperties({bool saveExternalData = false, Object? database});
```

Also changes `encodedProperties` from `Data?` to `Object?`.

**Why:** `DelegateDocument` previously managed Fleece/`MRoot` directly,
importing `dart:ffi`-dependent Fleece types. This meant `DelegateDocument` —
the core document class — could not compile on web.

Moving `MRoot` management into the native delegates (`FfiDocumentDelegate`,
`ProxyDocumentDelegate`, `NewDocumentDelegate`) places the Fleece concern
exactly where it belongs: in the implementations that use it. `DelegateDocument`
itself now has zero Fleece imports and works on any platform.

**Native behavior unchanged:** `FfiDocumentDelegate` and
`ProxyDocumentDelegate` each own their `MRoot` internally and implement
`createProperties()` / `encodeProperties()` with the same logic that was
previously in `DelegateDocument`. The refactoring is a mechanical move of code
between files, not a logic change.

The `NewDocumentDelegate` (extracted to `new_document_delegate.dart`) follows
the same pattern: it creates an `MRoot` from an empty `MutableDictionary` and
returns the native `Dictionary` wrapper.

**Files:**
- `lib/src/document/document.dart` — `DelegateDocument` now Fleece-free
- `lib/src/document/new_document_delegate.dart` — `NewDocumentDelegate` + `DocumentMContext` (extracted from document.dart)
- `lib/src/document/ffi_document.dart` — `FfiDocumentDelegate` owns its `MRoot`
- `lib/src/document/proxy_document.dart` — `ProxyDocumentDelegate` owns its `MRoot`

---

### 3. Remove `final` from abstract container and event types

**What:** Nine `abstract final class` declarations become `abstract class`:

- `Dictionary`, `MutableDictionary` (`lib/src/document/dictionary.dart`)
- `Array`, `MutableArray` (`lib/src/document/array.dart`)
- `Result` (`lib/src/query/result.dart`)
- `Conflict` (`lib/src/replication/conflict.dart`)
- `ReplicatorChange` (`lib/src/replication/replicator_change.dart`)
- `DocumentReplication`, `ReplicatedDocument` (`lib/src/replication/document_replication.dart`)

**Why:** `cbl_web` needs to provide:
- Map-backed property containers (`MapDictionary`, `MapArray`) for documents
- `WebResult` for query results
- `_WebConflict` for conflict resolution in the replicator
- `_WebReplicatorChange` and `_WebDocumentReplication` for replicator events

Dart's `final` modifier on abstract classes prevents subclassing outside the
defining library, which would force `cbl_web` to either duplicate the
interfaces or use unrelated wrapper types.

**What stays `final`:** The concrete Fleece-backed implementations —
`DictionaryImpl`, `MutableDictionaryImpl`, `ArrayImpl`, `MutableArrayImpl`,
`ResultImpl`, `ConflictImpl`, `ReplicatorChangeImpl`,
`DocumentReplicationImpl`, `ReplicatedDocumentImpl` — all remain `final`.
Only the abstract types that define the public interface are opened.

**Impact on existing users:** None. Removing `final` is additive — it does not
change the interface, behavior, or sealed-ness of the concrete types. These
abstract classes were never directly instantiable.

---

### 4. Export `FragmentImpl` / `MutableFragmentImpl` (`lib/cbl_backend.dart`)

**What:** Adds `FragmentImpl` and `MutableFragmentImpl` to the `show` list of
the existing `fragment.dart` export in `cbl_backend.dart`.

**Why:** `FragmentImpl` and `MutableFragmentImpl` have **zero Fleece/FFI
dependencies** — they only call methods on `ArrayInterface` and
`DictionaryInterface`. `cbl_web`'s `MapArray` and `MapDictionary` implement
those interfaces, so the fragment classes work with them directly.

The fragment classes use a single-object pattern where `operator[]` mutates
internal `_parent`/`_index`/`_key` state and returns `this`, keeping writes
connected to the original document data. This is essential for nested path
mutations like `doc['array'][0]['nested'].string = 'value'` — any
reimplementation risks breaking this contract.

**Native behavior unchanged:** The classes remain `final class`. The only
behavioral change is that `MutableFragmentImpl.fromDictionary` now accepts
`MutableDictionaryInterface` instead of `MutableDictionary`, consistent with
how `FragmentImpl.fromDictionary` already accepts `DictionaryInterface`. All
internal casts and dispatch logic are consolidated into a single `_mutate`
helper, replacing the per-setter `_checkHasParent` + `if (_key != null)` block
that previously appeared in every setter.

**Files:**
- `lib/cbl_backend.dart` — adds `FragmentImpl`, `MutableFragmentImpl` to exports

---

### 5. Extract shared accessor mixins (`lib/src/document/dictionary.dart`, `lib/src/query/result.dart`)

**What:** Introduces three new mixins and exports existing utilities:

- `DictionaryInterfaceMixin` — all typed getters (`string()`, `integer()`,
  etc.), `operator[]`, and `toPlainMap()` via a single abstract method
  `Object? cblValue(String key)`
- `MutableDictionaryInterfaceMixin` — all typed setters (`setString()`,
  `setInteger()`, etc.) via the abstract `setValue()` method
- `ResultInterfaceMixin` — dispatches `nameOrIndex` to internal
  `ArrayInterface` (for int) or `DictionaryInterface` (for String)

Also exports the existing `ArrayInterfaceMixin` (previously internal),
`coerceObject<T>()` (type coercion), and `CblConversions` (plain object
conversion).

**Why:** The typed accessor logic in `DictionaryImpl` and `ResultImpl` has no
Fleece dependencies — it delegates to `coerceObject<T>()` which is a pure Dart
function handling `int`/`double`/`bool`/`DateTime` conversions. Extracting this
into mixins follows the same pattern as the existing `ArrayInterfaceMixin`
(which was already extracted but not exported). Each backend implements only
the storage access:

```dart
// Native (Fleece-backed):
Object? cblValue(String key) => _dict.get(key)?.asNative(_dict);

// Web (Map-backed):
Object? cblValue(String key) => wrapWebValue(_data[key]);
```

Both get identical type coercion via the shared `coerceObject<T>()` function.
This guarantees behavioral parity across platforms — the same conversion rules
apply regardless of the storage backend.

**Native behavior unchanged:** `DictionaryImpl`, `MutableDictionaryImpl`, and
`ResultImpl` are refactored to use the mixins, but all method signatures,
return types, and behavior are identical. The refactoring is a mechanical
extraction — the same code executes via the mixin instead of inline methods.
The concrete classes remain `final`.

**Files:**
- `lib/src/document/dictionary.dart` — adds `DictionaryInterfaceMixin`, `MutableDictionaryInterfaceMixin`; refactors `DictionaryImpl` / `MutableDictionaryImpl`
- `lib/src/query/result.dart` — adds `ResultInterfaceMixin`; refactors `ResultImpl`
- `lib/cbl_backend.dart` — exports new mixins, `ArrayInterfaceMixin`, `coerceObject`, `CblConversions`

---

## `package:cbl_web` — How it plugs in

`cbl_web` registers its backends on `CblBackend` at startup:

```dart
CblBackend.asyncDatabase = WebAsyncDatabaseBackend();
CblBackend.asyncReplicator = WebAsyncReplicatorBackend();
```

From that point, `Database.openAsync(...)` in `package:cbl` routes to
`WebAsyncDatabaseBackend.open(...)`, which uses the Couchbase Lite JavaScript
SDK via `dart:js_interop`. Documents are represented using `WebDocumentDelegate`
(Map-backed, no Fleece) combined with the standard `DelegateDocument` from
`package:cbl/cbl_backend.dart`.

### Initialization: auto-init via Flutter plugin registration

Native `cbl` lazily initializes by calling `ensureInitializedForCurrentIsolate()`
inside `WorkerDatabase.open()` — a synchronous call that loads the native
libraries on first use.

Web initialization requires loading a WebAssembly binary, which is inherently
async. The design mirrors the native lazy-init pattern using a stored `Future`:

1. **`CblWebPlugin.registerWith(registrar)`** — Flutter calls this automatically
   before user code runs. It fires `ensureWebInitialized()`, which starts WASM
   loading and stores the `Future`:
   ```dart
   // cbl_web_plugin.dart
   static void registerWith(dynamic registrar) {
     ensureWebInitialized();
   }

   // couchbase_lite_web.dart
   Future<void>? _initFuture;
   Future<void> ensureWebInitialized() =>
       _initFuture ??= CouchbaseLiteWeb._doInit();
   ```
2. **`WebAsyncDatabaseBackend.open()`** (and all other backend methods) awaits
   that stored `Future` before proceeding with JS calls:
   ```dart
   await ensureWebInitialized();
   ```

This avoids any timing race: awaiting an already-completed `Future` is
essentially free in Dart, and if `open()` is called before WASM finishes
loading, it simply waits for it. From the caller's perspective, `await
Database.openAsync()` always returns only after the backend is ready.

`CouchbaseLiteWeb.init()` is also available as an explicit pre-warm for apps
that want to surface initialization errors (e.g., missing WASM file) before the
first database call, or for plain Dart web apps not using Flutter's plugin
registration.

### Why a separate package rather than adding web support directly to `cbl`?

`cbl` has 50+ files importing `dart:ffi` or `dart:io`. Making the entire
package compile on web via conditional import stubs would touch nearly every
file, producing a diff that is hard to review and harder to maintain. A separate
`cbl_web` package:

- Keeps the web code self-contained
- Requires only the targeted changes described above (5 new files, 15 modified files in `cbl`)
- Is architecturally aligned with how Flutter itself handles platform plugins

---

## Summary of `cbl` changes

| File | Change | Justification |
|------|--------|---------------|
| `lib/src/support/backend.dart` | New | Backend registry interfaces + `CblBackend` |
| `lib/src/support/backend_default.dart` | New | Native default (WorkerDatabase / ProxyReplicator) |
| `lib/src/support/backend_web_stub.dart` | New | Web stub (throws until backend registered) |
| `lib/cbl_backend.dart` | New | Backend implementor exports |
| `lib/src/document/new_document_delegate.dart` | New (extracted) | NewDocumentDelegate + DocumentMContext own MRoot |
| `lib/src/document/document.dart` | Modified | Remove Fleece imports; refactor DocumentDelegate |
| `lib/src/document/ffi_document.dart` | Modified | FfiDocumentDelegate owns its MRoot |
| `lib/src/document/proxy_document.dart` | Modified | ProxyDocumentDelegate owns its MRoot |
| `lib/src/document/dictionary.dart` | Modified | Remove `final`; add `DictionaryInterfaceMixin`, `MutableDictionaryInterfaceMixin`; refactor impls to use mixins |
| `lib/src/document/array.dart` | Modified | Remove `final` from Array, MutableArray |
| `lib/src/document/fragment.dart` | Modified | Broaden `MutableFragmentImpl.fromDictionary` param from `MutableDictionary` to `MutableDictionaryInterface`; replace per-setter `_checkHasParent` + dispatch with a single `_mutate` helper |
| `lib/src/query/result.dart` | Modified | Remove `final`; add `ResultInterfaceMixin`; refactor `ResultImpl` to use mixin |
| `lib/src/replication/conflict.dart` | Modified | Remove `final` from Conflict |
| `lib/src/replication/replicator_change.dart` | Modified | Remove `final` from ReplicatorChange |
| `lib/src/replication/document_replication.dart` | Modified | Remove `final` from DocumentReplication, ReplicatedDocument |
| `lib/src/replication.dart` | Modified | Export ReplicatorChangeListener, DocumentReplicationListener |
| `lib/src/database/database.dart` | Modified | Route async factories through CblBackend |
| `lib/src/replication/replicator.dart` | Modified | Route AsyncReplicator through CblBackend |
| `lib/cbl.dart` | Modified | Export backend types |
| `test/replication/conflict_resolver_test.dart` | Modified | Update test to new DocumentDelegate API |

**Total: 5 new files, 15 modified files.**
