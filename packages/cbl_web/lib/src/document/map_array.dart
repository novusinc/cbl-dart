import 'dart:collection';
import 'dart:convert';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show FragmentImpl, MutableFragmentImpl;

import 'map_dictionary.dart';

/// A pure-Dart [Array] implementation backed by a [List].
class MapArray with IterableMixin<Object?> implements Array {
  MapArray(List<Object?> data) : _data = List.unmodifiable(data);

  final List<Object?> _data;

  @override
  int get length => _data.length;

  void _checkIndex(int index) {
    if (index < 0 || index >= _data.length) {
      throw RangeError.index(index, this);
    }
  }

  @override
  T? value<T extends Object>(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is T) return v;
    return null;
  }

  @override
  String? string(int index) {
    _checkIndex(index);
    final v = _data[index];
    return v is String ? v : null;
  }

  @override
  int integer(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  double float(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is num) return v.toDouble();
    return 0.0;
  }

  @override
  num? number(int index) {
    _checkIndex(index);
    final v = _data[index];
    return v is num ? v : null;
  }

  @override
  bool boolean(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is bool) return v;
    if (v is num) return v.toInt() != 0;
    return false;
  }

  @override
  DateTime? date(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  @override
  Blob? blob(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is Blob) return v;
    return null;
  }

  @override
  Array? array(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is Array) return v;
    if (v is List<Object?>) return MapArray(v);
    return null;
  }

  @override
  Dictionary? dictionary(int index) {
    _checkIndex(index);
    final v = _data[index];
    if (v is Dictionary) return v;
    if (v is Map<String, Object?>) return MapDictionary(v);
    return null;
  }

  @override
  List<Object?> toPlainList() => _data.map(_toPlainObject).toList();

  @override
  Fragment operator [](int index) {
    _checkIndex(index);
    return FragmentImpl.fromArray(this, index: index);
  }

  @override
  MutableArray toMutable() => MapMutableArray(List.of(_data));

  @override
  String toJson() => jsonEncode(toPlainList());

  @override
  Iterator<Object?> get iterator => Iterable.generate(length, value).iterator;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapArray && _listEquals(_data, other._data);

  @override
  int get hashCode => Object.hashAll(_data);

  @override
  String toString() => toPlainList().toString();
}

/// A mutable pure-Dart [MutableArray] implementation backed by a [List].
class MapMutableArray extends MapArray implements MutableArray {
  MapMutableArray(List<Object?> data)
    : _mutableData = data,
      super(data);

  final List<Object?> _mutableData;

  @override
  void setValue(Object? value, {required int at}) {
    _checkIndex(at);
    _mutableData[at] = _convertValue(value);
  }

  @override
  void setString(String? value, {required int at}) => setValue(value, at: at);

  @override
  void setInteger(int value, {required int at}) => setValue(value, at: at);

  @override
  void setFloat(double value, {required int at}) => setValue(value, at: at);

  @override
  void setNumber(num? value, {required int at}) => setValue(value, at: at);

  @override
  void setBoolean(bool value, {required int at}) => setValue(value, at: at);

  @override
  void setDate(DateTime? value, {required int at}) =>
      setValue(value?.toIso8601String(), at: at);

  @override
  void setBlob(Blob? value, {required int at}) => setValue(value, at: at);

  @override
  void setArray(Array? value, {required int at}) => setValue(value, at: at);

  @override
  void setDictionary(Dictionary? value, {required int at}) =>
      setValue(value, at: at);

  @override
  void addValue(Object? value) => _mutableData.add(value);

  @override
  void addString(String? value) => addValue(value);

  @override
  void addInteger(int value) => addValue(value);

  @override
  void addFloat(double value) => addValue(value);

  @override
  void addNumber(num? value) => addValue(value);

  @override
  void addBoolean(bool value) => addValue(value);

  @override
  void addDate(DateTime? value) => addValue(value?.toIso8601String());

  @override
  void addBlob(Blob? value) => addValue(value);

  @override
  void addArray(Array? value) => addValue(value);

  @override
  void addDictionary(Dictionary? value) => addValue(value);

  @override
  void insertValue(Object? value, {required int at}) {
    if (at < 0 || at > _mutableData.length) {
      throw RangeError.index(at, this, 'at');
    }
    _mutableData.insert(at, value);
  }

  @override
  void insertString(String? value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertInteger(int value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertFloat(double value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertNumber(num? value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertBoolean(bool value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertDate(DateTime? value, {required int at}) =>
      insertValue(value?.toIso8601String(), at: at);

  @override
  void insertBlob(Blob? value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertArray(Array? value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void insertDictionary(Dictionary? value, {required int at}) =>
      insertValue(value, at: at);

  @override
  void setData(Iterable<Object?> data) {
    _mutableData
      ..clear()
      ..addAll(data.map(_convertValue));
  }

  @override
  void removeValue(int index) {
    if (index < 0 || index >= _mutableData.length) {
      throw RangeError.index(index, this);
    }
    _mutableData.removeAt(index);
  }

  @override
  MutableArray? array(int index) {
    _checkIndex(index);
    final v = _mutableData[index];
    if (v is MutableArray) return v;
    if (v is Array) {
      final mutable = v.toMutable();
      _mutableData[index] = mutable;
      return mutable;
    }
    if (v is List<Object?>) {
      final mutable = MapMutableArray(List.of(v));
      _mutableData[index] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableDictionary? dictionary(int index) {
    _checkIndex(index);
    final v = _mutableData[index];
    if (v is MutableDictionary) return v;
    if (v is Dictionary) {
      final mutable = v.toMutable();
      _mutableData[index] = mutable;
      return mutable;
    }
    if (v is Map<String, Object?>) {
      final mutable = MapMutableDictionary(Map.of(v));
      _mutableData[index] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableFragment operator [](int index) {
    _checkIndex(index);
    return MutableFragmentImpl.fromArray(this, index: index);
  }

  @override
  MutableArray toMutable() => MapMutableArray(List.of(_mutableData));
}

// === Helpers ===

Object? _toPlainObject(Object? value) {
  if (value is Dictionary) return value.toPlainMap();
  if (value is Array) return value.toPlainList();
  if (value is Map<String, Object?>) {
    return value.map((k, v) => MapEntry(k, _toPlainObject(v)));
  }
  if (value is List<Object?>) return value.map(_toPlainObject).toList();
  return value;
}

/// Converts values that need special serialization (e.g., DateTime → ISO8601).
/// Matches the conversion applied in MapMutableDictionary.
Object? _convertValue(Object? value) {
  if (value is DateTime) return value.toIso8601String();
  return value;
}

bool _listEquals(List<Object?> a, List<Object?> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
