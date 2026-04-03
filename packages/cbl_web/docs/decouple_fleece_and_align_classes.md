# Decouple Fleece from Core Classes — Architecture Plan

*Created: 2026-04-03*
*Status: Future work — tracked for when we're ready to refactor*

## Problem

The `cbl` package's `DictionaryImpl`, `ArrayImpl`, and `ResultImpl` are ~95-96%
generic logic, but ~4-5% Fleece-coupled storage code makes them unusable by
`cbl_web`. This forces `cbl_web` to maintain parallel implementations
(`MapDictionary`, `MapArray`, `WebResult`) that duplicate the type coercion,
accessor, and conversion logic. These diverge over time and introduce bugs (e.g.,
the `toJson()` bug where web used `Map.toString()` instead of JSON encoding).

## Current State

### What's Already Decoupled

- **`ArrayInterfaceMixin`** (`packages/cbl/lib/src/document/array.dart`) — all
  typed getters (`string()`, `integer()`, `array()`, etc.) are fully generic.
  They call an abstract `cblValue(int index)` method. Any backend can implement
  that one method and get all accessors for free.
- **`coerceObject()`** (`packages/cbl/lib/src/document/common.dart`) — type
  coercion logic (JS number → Dart int/double, date parsing, etc.) is completely
  Fleece-free.
- **`CblConversions.convertToPlainObject()`** — used by `toPlainMap()` /
  `toPlainList()`, also generic.
- **`FragmentImpl` / `MutableFragmentImpl`** — zero native deps; works with any
  `ArrayInterface` / `DictionaryInterface`. Already being exported for `cbl_web`
  reuse (Round 5 fix C1).

### What's Still Coupled (Per Class)

**`DictionaryImpl`** (~200 lines, 8-10 Fleece-specific):
```
MDict _dict                                    ← storage field
int get length => _dict.length                 ← storage access
coerceObject(_dict.get(key)?.asNative(_dict))  ← value retrieval
_dict.iterable                                 ← iteration
MDict.asCopy(...)                              ← deep copy for toMutable()
FleeceEncoder.json.encodeWith(encodeTo)        ← JSON encoding
```
Everything else (typed getters, operator[], equality, toPlainMap) is generic.

**`ArrayImpl`** (~280 lines, 8-10 Fleece-specific):
```
MArray _array                                  ← storage field
int get length => _array.length                ← storage access
_array.get(index)?.asNative(_array)            ← value retrieval
_array.iterable                                ← iteration
MArray.asCopy(...)                             ← deep copy for toMutable()
FleeceEncoder.json.encodeWith(encodeTo)        ← JSON encoding
```
`ArrayInterfaceMixin` already extracts the generic accessor logic.

**`ResultImpl`** (~200 lines, 10-15 Fleece-specific):
```
fl.Array columnValues                          ← Fleece Array field
MRoot/MContext constructors                    ← Fleece lifecycle
FleeceEncoder.json.encodeWith(...)             ← JSON encoding
```
All typed getters delegate to internal `_array` and `_dictionary` — fully generic.

### What `cbl_web` Maintains Separately

| cbl_web class | cbl equivalent | Why duplicated |
|---|---|---|
| `MapDictionary` / `MapMutableDictionary` | `DictionaryImpl` / `MutableDictionaryImpl` | Fleece storage |
| `MapArray` / `MapMutableArray` | `ArrayImpl` / `MutableArrayImpl` | Fleece storage |
| `WebResult` / `WebResultSet` | `ResultImpl` / `ResultSetImpl` | Fleece encoding |
| ~~`MapFragment` etc.~~ | `FragmentImpl` / `MutableFragmentImpl` | ~~Not exported~~ (fixed in Round 5) |

## Proposed Architecture

### Step 1: Extract `DictionaryInterfaceMixin`

Parallel to the existing `ArrayInterfaceMixin`. Abstract one method
(`cblValue(String key)`) and move all typed getters into the mixin:

```dart
// In packages/cbl/lib/src/document/dictionary.dart

mixin DictionaryInterfaceMixin implements DictionaryInterface {
  /// Subclasses provide raw value access — Fleece, Map, or any backend.
  Object? cblValue(String key);

  @override
  String? string(String key) => coerceObject<String>(cblValue(key));

  @override
  int integer(String key) => coerceObject<int>(cblValue(key)) ?? 0;

  @override
  double float(String key) =>
      coerceObject<double>(cblValue(key)) ?? 0.0;

  // ... all other typed getters, toPlainMap(), operator[], etc.
}
```

`DictionaryImpl` becomes:
```dart
final class DictionaryImpl
    with DictionaryInterfaceMixin
    implements Dictionary, FleeceEncodable {
  DictionaryImpl(this._dict);
  final MDict _dict;

  @override
  int get length => _dict.length;

  @override
  Object? cblValue(String key) => _dict.get(key)?.asNative(_dict);

  // Only Fleece-specific methods remain here
}
```

`MapDictionary` becomes:
```dart
final class MapDictionary
    with DictionaryInterfaceMixin
    implements Dictionary {
  MapDictionary(this._data);
  final Map<String, Object?> _data;

  @override
  int get length => _data.length;

  @override
  Object? cblValue(String key) => _data[key];
}
```

### Step 2: Slim Down Array Classes

`ArrayInterfaceMixin` already exists. Verify `MapArray` uses it (or migrate to
use it). The mixin's `cblValue(int index)` abstraction is the same pattern.

### Step 3: Extract Result Base Class or Mixin

Result typed getters all delegate to an internal Dictionary and Array. Extract
a `ResultMixin` that takes a `Dictionary` and `Array` (interface types) and
implements all the typed accessors. Both `ResultImpl` (Fleece) and `WebResult`
(Map) provide their backend-specific dictionary/array.

### Step 4: Unify `toJson()`

Both backends need `toJson()`. Options:
- Inject a `String Function(Map<String, Object?>)` encoder
- Or just use `jsonEncode(toPlainMap())` everywhere — `toPlainMap()` is already
  generic. The Fleece path through `FleeceEncoder` is an optimization (avoids
  building an intermediate Map), but `jsonEncode(toPlainMap())` is correct and
  simpler.

### Step 5: Delete `cbl_web` Duplicates

Once the mixins are in place and `cbl_web` classes use them, the duplicated
type coercion and accessor logic can be removed from `cbl_web`. The web classes
shrink to just their storage fields + `cblValue()` implementation.

## Impact Assessment

| Metric | Before | After |
|---|---|---|
| Lines of duplicated accessor logic | ~400 (across MapDictionary, MapArray, WebResult) | 0 |
| Fragment classes in cbl_web | 3 custom (buggy) | 0 (reuse from cbl) |
| Risk of behavioral divergence | High — bugs like `toJson()` | Eliminated for shared logic |
| Fleece-specific code in DictionaryImpl | ~200 lines | ~20 lines |

## Files Affected

### cbl package (add mixins, export more)
- `packages/cbl/lib/src/document/dictionary.dart` — extract `DictionaryInterfaceMixin`
- `packages/cbl/lib/src/document/array.dart` — verify `ArrayInterfaceMixin` coverage
- `packages/cbl/lib/src/query/result.dart` — extract `ResultMixin` or base class
- `packages/cbl/lib/cbl_backend.dart` — export new mixins

### cbl_web package (consume mixins, delete duplicates)
- `packages/cbl_web/lib/src/document/map_dictionary.dart` — use `DictionaryInterfaceMixin`
- `packages/cbl_web/lib/src/document/map_array.dart` — use `ArrayInterfaceMixin`
- `packages/cbl_web/lib/src/query/web_result.dart` — use `ResultMixin`

## Prerequisites

- Complete Round 5 production-readiness fixes first (the current plan)
- `FragmentImpl` / `MutableFragmentImpl` export (Round 5 C1) is a prerequisite
  and proves the pattern works

## Risks

- Changing `cbl` internals could break native platform behavior — needs thorough
  testing with `cbl_e2e_tests_standalone_dart` and `cbl_e2e_tests_flutter`
- Mixin extraction must preserve exact behavioral parity (same coercion rules,
  same null handling, same default values)
- `toJson()` optimization: native path via `FleeceEncoder` is faster than
  `jsonEncode(toPlainMap())` — keep the fast path for native, use the generic
  path for web
