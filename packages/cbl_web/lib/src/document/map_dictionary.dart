import 'dart:collection';
import 'dart:convert';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart'
    show DictionaryInterfaceMixin, MutableDictionaryInterfaceMixin;

import 'map_array.dart';
import 'web_value_wrapper.dart';

/// A pure-Dart [Dictionary] implementation backed by a [Map].
///
/// Uses [DictionaryInterfaceMixin] for all typed getters, sharing the same
/// type coercion logic as the native Fleece-backed implementation.
class MapDictionary
    with IterableMixin<String>, DictionaryInterfaceMixin
    implements Dictionary {
  MapDictionary(Map<String, Object?> data) : _data = Map.unmodifiable(data);

  final Map<String, Object?> _data;

  @override
  int get length => _data.length;

  @override
  List<String> get keys => _data.keys.toList();

  @override
  Object? cblValue(String key) => wrapWebValue(_data[key]);

  @override
  bool contains(Object? element) =>
      element is String && _data.containsKey(element);

  @override
  MutableDictionary toMutable() => MapMutableDictionary(Map.of(_data));

  @override
  String toJson() => jsonEncode(toPlainMap());

  @override
  Iterator<String> get iterator => _data.keys.iterator;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapDictionary && _mapEquals(_data, other._data);

  @override
  int get hashCode => Object.hashAll(_data.entries);

  @override
  String toString() => toPlainMap().toString();
}

/// A mutable pure-Dart [MutableDictionary] implementation backed by a [Map].
///
/// Uses [MutableDictionaryInterfaceMixin] for all typed setters, sharing the
/// same delegation-to-setValue pattern as the native implementation.
class MapMutableDictionary extends MapDictionary
    with MutableDictionaryInterfaceMixin
    implements MutableDictionary {
  MapMutableDictionary(Map<String, Object?> data)
    : _mutableData = data,
      super(data);

  final Map<String, Object?> _mutableData;

  @override
  void setValue(Object? value, {required String key}) =>
      _mutableData[key] = _convertValue(value);

  @override
  void setData(Map<String, Object?> data) {
    _mutableData.clear();
    _mutableData.addAll(
      data.map((k, v) => MapEntry(k, _convertValue(v))),
    );
  }

  @override
  void removeValue(String key) => _mutableData.remove(key);

  /// Lazily promotes raw Lists and immutable Arrays to [MutableArray].
  /// The promoted value is written back to the backing map so subsequent
  /// accesses return the same mutable instance.
  @override
  MutableArray? array(String key) {
    final v = _mutableData[key];
    if (v is MutableArray) return v;
    if (v is Array) {
      final mutable = v.toMutable();
      _mutableData[key] = mutable;
      return mutable;
    }
    if (v is List<Object?>) {
      final mutable = MapMutableArray(List.of(v));
      _mutableData[key] = mutable;
      return mutable;
    }
    return null;
  }

  /// Lazily promotes raw Maps and immutable Dictionaries to
  /// [MutableDictionary]. Same write-back pattern as [array].
  @override
  MutableDictionary? dictionary(String key) {
    final v = _mutableData[key];
    if (v is MutableDictionary) return v;
    if (v is Dictionary) {
      final mutable = v.toMutable();
      _mutableData[key] = mutable;
      return mutable;
    }
    if (v is Map<String, Object?>) {
      final mutable = MapMutableDictionary(Map.of(v));
      _mutableData[key] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableDictionary toMutable() => MapMutableDictionary(
    Map.of(_mutableData),
  );
}

// === Helpers ===

Object? _convertValue(Object? value) {
  if (value is DateTime) return value.toIso8601String();
  return value;
}

bool _mapEquals(Map<String, Object?> a, Map<String, Object?> b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (a[key] != b[key]) return false;
  }
  return true;
}
