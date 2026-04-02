# cbl_web

Web platform support for [cbl](https://pub.dev/packages/cbl) — Couchbase Lite
for Dart and Flutter.

Powered by the [Couchbase Lite JavaScript SDK](https://docs.couchbase.com/couchbase-lite-javascript/current/index.html)
via WebAssembly.

> [!NOTE]
> This package is not yet published on pub.dev. It is part of the
> [cbl-dart](https://github.com/cbl-dart/cbl-dart) repository.

## Features

- **SQL++ Queries** — Query documents using SQL++. Some operators are
  unsupported; see [Limitations](#limitations).
- **Live Queries** — Reactive, auto-updating query results.
- **Data Sync** — Bi-directional sync with Couchbase Server via Sync Gateway.
  _Enterprise Edition_
- **Encryption** — Database encryption at rest, handled by the CBL-JS SDK.
  _Enterprise Edition_

## Getting Started

### 1. Add dependencies

```yaml
# pubspec.yaml
dependencies:
  cbl: ^4.0.0
  cbl_web: ^4.0.0-dev.1

hooks:
  user_defines:
    cbl:
      edition: community  # or 'enterprise'
```

### 2. Install the JavaScript library

Run the setup script once after adding the dependency. It reads your edition
from `pubspec.yaml`, installs the correct npm package, and copies the JS/WASM
files into your project's `web/` directory.

```bash
dart run cbl_web:setup
```

> [!IMPORTANT]
> Re-run `dart run cbl_web:setup` whenever you update the `cbl_web` package
> version or change editions.

### 3. Initialize on web

`cbl_web` is a Flutter web plugin. It uses Flutter's plugin registration hook
(`CblWebPlugin.registerWith`) to begin loading the WASM binary in the background
as soon as the app starts, before any user code runs. `Database.openAsync()`
awaits that background load internally, so by the time your first database call
resolves, initialization is complete — no timing issues.

```dart
import 'package:cbl/cbl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Same API on all platforms — no platform check needed
  final db = await Database.openAsync('my-app');
  final collection = await db.defaultCollection;
  await collection.saveDocument(
    MutableDocument({'greeting': 'hello', 'platform': 'web'}),
  );
}
```

If you need to surface initialization errors before the first database call
(e.g., to show a loading screen or handle a missing WASM file), you can
await initialization explicitly:

```dart
import 'package:cbl_web/cbl_web.dart';

await CouchbaseLiteWeb.init();
```

## Enterprise Edition

Enterprise features (sync, encryption) require the EE edition. Set it in your
`pubspec.yaml` and re-run setup:

```yaml
hooks:
  user_defines:
    cbl:
      edition: enterprise
```

```bash
dart run cbl_web:setup
```

## Limitations

Couchbase Lite for JavaScript has fewer features than the native C SDK. These
limitations are documented in the
[Couchbase Lite JS documentation](https://docs.couchbase.com/couchbase-lite-javascript/current/index.html).

### Unsupported features (throw `UnsupportedError`)

| Feature | Reason |
|---------|--------|
| `Database.copy()` | Not exposed by the JS API |
| Runtime `createCollection()` | CBL-JS requires collections at open time |
| Runtime `createIndex()` | CBL-JS requires indexes at open time |
| `deleteCollection()` | Not supported in CBL-JS |
| Typed documents | Requires code generation not available on web |
| Full-text search indexes | Not supported in CBL-JS |
| JSON query representation | CBL-JS only supports SQL++ strings |
| Peer-to-peer sync | Not supported in CBL-JS |
| `SyncDatabase` | Web is async-only |

### Unsupported SQL++ syntax (throw `UnsupportedError`)

The JS SQL++ engine does not support all operators. See the
[query limitations reference](https://docs.couchbase.com/couchbase-lite-javascript/current/query-n1ql-mobile.html)
for the full list. Notable gaps:

| Operator/Feature | Notes |
|-----------------|-------|
| `MATCH()` | Full-text search — not supported |
| `COLLATE` | Not supported |
| `EXISTS` | Not supported |
| `UNION`, `INTERSECT`, `EXCEPT` | Set operations — not supported |
| `RIGHT OUTER JOIN`, `NEST`, `UNNEST` | Only `LEFT OUTER JOIN` is supported |
| Vector search | Not supported |

When the JS engine rejects a query at runtime, `cbl_web` catches the error and
rethrows it as `UnsupportedError` with a link to the limitations documentation.

### Storage

Web databases are stored in the browser's IndexedDB. Browser storage quotas
apply. There is no equivalent to `Database.copy()` or filesystem-level backup.

### Other notes

- **Encryption** is handled by the `@couchbase/lite-js` Enterprise Edition SDK
  using AES-GCM via the browser's Web Crypto API. `cbl_web` passes the
  encryption key through to the JS API as a password — it does not implement
  its own cryptography. Encrypted databases are not portable between web and
  native platforms.

> [!CAUTION]
> On web, **indexed properties and document IDs are NOT encrypted** due to
> IndexedDB constraints. Only non-indexed document body data is encrypted.
> See the [CBL-JS encryption docs](https://docs.couchbase.com/couchbase-lite-javascript/current/encryption.html)
> for details.
- **Replicator pending document tracking**
  (`pendingDocumentIdsInCollection`, `isDocumentPendingInCollection`) is not
  supported by CBL-JS and returns empty/false.
- **QueryIndex introspection** (`collection.index(name)`) is not exposed by the
  JS API and returns `null`.

## Web-Only APIs

The `@couchbase/lite-js` SDK has features not in the cross-platform `cbl`
interfaces. These are exposed as extra methods on the web classes. Import
`package:cbl_web/cbl_web.dart` and cast to access them:

```dart
import 'package:cbl_web/cbl_web.dart';

// Database extras
final webDb = db as WebDatabase;
await webDb.decrypt('password');
final blobCount = await webDb.countBlobs();
WebDatabase.debugMode();  // Enable verbose SDK logging

// Collection extras
final webCol = collection as WebCollection;
final ids = await webCol.documentIDs();
final deleted = await webCol.deletedDocumentIDs();
await webCol.purgeMultiple(['doc1', 'doc2']);
await webCol.eachDocument((doc) => print(doc.id));

// Query extras
final webQuery = query as WebQuery;
print(webQuery.columnNames);
webQuery.interrupt();  // Cancel a long-running query
await webQuery.setParametersFromMap({'type': 'task'});

// Custom N1QL functions (web-only)
WebQuery.registerUserFunction('SQUARE', (args) {
  final n = args[0] as num;
  return n * n;
});
```

See [docs/CBL_JS_GAP_ANALYSIS.md](docs/CBL_JS_GAP_ANALYSIS.md) for the full
feature comparison between CBL-JS and our implementation.

## Architecture

`cbl_web` implements the same `AsyncDatabase` / `AsyncReplicator` interfaces as
the native `cbl` package. It plugs in via the `CblBackend` registry in
`package:cbl/cbl_backend.dart`. See
[WEB_ARCHITECTURE.md](../../WEB_ARCHITECTURE.md) for a full explanation of the
design.
