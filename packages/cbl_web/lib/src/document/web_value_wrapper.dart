import 'package:cbl/cbl.dart';

import 'map_array.dart';
import 'map_dictionary.dart';

/// Wraps raw Dart collections into cbl-compatible types so that
/// [coerceObject] (from cbl) succeeds for Array/Dictionary type checks.
///
/// The native backend doesn't need this because Fleece's `asNative()` already
/// returns wrapped `ArrayImpl`/`DictionaryImpl` instances. On web, document
/// data is stored as plain `Map<String, Object?>` and `List<Object?>`, which
/// need wrapping before the shared mixin accessors can coerce them.
Object? wrapWebValue(Object? value) {
  if (value is Array || value is Dictionary) return value;
  if (value is List<Object?>) return MapArray(value);
  if (value is Map<String, Object?>) return MapDictionary(value);
  return value;
}
