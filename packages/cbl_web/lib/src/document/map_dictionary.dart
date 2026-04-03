import 'dart:collection';
import 'dart:convert';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show FragmentImpl, MutableFragmentImpl;

import 'map_array.dart';

/// A pure-Dart [Dictionary] implementation backed by a [Map].
///
/// Used by the web backend to provide document property access without
/// requiring Fleece or dart:ffi.
class MapDictionary with IterableMixin<String> implements Dictionary {
  MapDictionary(Map<String, Object?> data) : _data = Map.unmodifiable(data);

  final Map<String, Object?> _data;

  @override
  int get length => _data.length;

  @override
  List<String> get keys => _data.keys.toList();

  @override
  T? value<T extends Object>(String key) => _coerce<T>(_data[key]);

  @override
  String? string(String key) {
    final v = _data[key];
    return v is String ? v : null;
  }

  @override
  int integer(String key) {
    final v = _data[key];
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  double float(String key) {
    final v = _data[key];
    if (v is num) return v.toDouble();
    return 0.0;
  }

  @override
  num? number(String key) {
    final v = _data[key];
    return v is num ? v : null;
  }

  @override
  bool boolean(String key) {
    final v = _data[key];
    if (v is bool) return v;
    if (v is num) return v.toInt() != 0;
    return false;
  }

  @override
  DateTime? date(String key) {
    final v = _data[key];
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  @override
  Blob? blob(String key) {
    final v = _data[key];
    if (v is Blob) return v;
    return null;
  }

  @override
  Array? array(String key) {
    final v = _data[key];
    if (v is Array) return v;
    if (v is List<Object?>) return MapArray(v);
    return null;
  }

  @override
  Dictionary? dictionary(String key) {
    final v = _data[key];
    if (v is Dictionary) return v;
    if (v is Map<String, Object?>) return MapDictionary(v);
    return null;
  }

  @override
  bool contains(Object? element) =>
      element is String && _data.containsKey(element);

  @override
  Map<String, Object?> toPlainMap() => _toPlainMap(_data);

  @override
  Fragment operator [](String key) =>
      FragmentImpl.fromDictionary(this, key: key);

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
class MapMutableDictionary extends MapDictionary implements MutableDictionary {
  MapMutableDictionary(Map<String, Object?> data)
    : _mutableData = data,
      super(data);

  final Map<String, Object?> _mutableData;

  @override
  void setValue(Object? value, {required String key}) =>
      _mutableData[key] = _convertValue(value);

  @override
  void setString(String? value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setInteger(int value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setFloat(double value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setNumber(num? value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setBoolean(bool value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setDate(DateTime? value, {required String key}) =>
      _mutableData[key] = value?.toIso8601String();

  @override
  void setBlob(Blob? value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setArray(Array? value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setDictionary(Dictionary? value, {required String key}) =>
      _mutableData[key] = value;

  @override
  void setData(Map<String, Object?> data) {
    _mutableData.clear();
    _mutableData.addAll(data.map((k, v) => MapEntry(k, _convertValue(v))));
  }

  @override
  void removeValue(String key) => _mutableData.remove(key);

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
  MutableFragment operator [](String key) =>
      MutableFragmentImpl.fromDictionary(this, key: key);

  @override
  MutableDictionary toMutable() => MapMutableDictionary(
    Map.of(_mutableData),
  );
}

// === Helpers ===

T? _coerce<T>(Object? value) {
  if (value is T) return value;
  if (T == int && value is num) return value.toInt() as T;
  if (T == double && value is num) return value.toDouble() as T;
  if (T == DateTime && value is String) return DateTime.tryParse(value) as T?;
  return null;
}

Object? _convertValue(Object? value) {
  if (value is DateTime) return value.toIso8601String();
  return value;
}

Map<String, Object?> _toPlainMap(Map<String, Object?> data) => {
  for (final entry in data.entries)
    entry.key: _toPlainObject(entry.value),
};

Object? _toPlainObject(Object? value) {
  if (value is Dictionary) return value.toPlainMap();
  if (value is Array) return value.toPlainList();
  if (value is Map<String, Object?>) return _toPlainMap(value);
  if (value is List<Object?>) return value.map(_toPlainObject).toList();
  return value;
}

bool _mapEquals(Map<String, Object?> a, Map<String, Object?> b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (a[key] != b[key]) return false;
  }
  return true;
}
