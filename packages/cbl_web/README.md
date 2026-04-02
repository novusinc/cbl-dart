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
- **Encryption** — AES-256 database encryption at rest. _Enterprise Edition_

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
| Full-text search indexes | Not supported in CBL-JS |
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

## Architecture

`cbl_web` implements the same `AsyncDatabase` / `AsyncReplicator` interfaces as
the native `cbl` package. It plugs in via the `CblBackend` registry in
`package:cbl/cbl_backend.dart`. See [ARCHITECTURE.md](../../ARCHITECTURE.md)
for a full explanation of the design.
