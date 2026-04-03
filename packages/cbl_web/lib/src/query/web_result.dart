import 'dart:collection';

import 'package:cbl/cbl.dart';
import 'package:meta/meta.dart';

import '../document/map_array.dart';
import '../document/map_dictionary.dart';

/// Web implementation of [Result] backed by a plain Dart [Map].
final class WebResult with IterableMixin<String> implements Result {
  WebResult(this._data, this._columnNames);

  final Map<String, Object?> _data;
  final List<String> _columnNames;

  Object? _resolve(Object nameOrIndex) {
    if (nameOrIndex is int) {
      if (nameOrIndex < 0 || nameOrIndex >= _columnNames.length) {
        throw RangeError.index(nameOrIndex, _columnNames);
      }
      return _data[_columnNames[nameOrIndex]];
    }
    if (nameOrIndex is String) {
      return _data[nameOrIndex];
    }
    throw ArgumentError.value(nameOrIndex, 'nameOrIndex');
  }

  @override
  int get length => _columnNames.length;

  @override
  List<String> get keys => _columnNames;

  @override
  Iterator<String> get iterator => _columnNames.iterator;

  @override
  T? value<T extends Object>(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    return v is T ? v : null;
  }

  @override
  String? string(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    return v is String ? v : null;
  }

  @override
  int integer(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  double float(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    if (v is num) return v.toDouble();
    return 0.0;
  }

  @override
  num? number(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    return v is num ? v : null;
  }

  @override
  bool boolean(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    if (v is bool) return v;
    if (v is num) return v.toInt() != 0;
    return false;
  }

  @override
  DateTime? date(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  @override
  Blob? blob(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    return v is Blob ? v : null;
  }

  @override
  Array? array(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    if (v is Array) return v;
    if (v is List<Object?>) return MapArray(v);
    return null;
  }

  @override
  Dictionary? dictionary(Object nameOrIndex) {
    final v = _resolve(nameOrIndex);
    if (v is Dictionary) return v;
    if (v is Map<String, Object?>) return MapDictionary(v);
    return null;
  }

  @override
  bool contains(Object? element) =>
      element is String && _data.containsKey(element);

  @override
  Fragment operator [](Object indexOrKey) {
    // Result does not implement Fragment subscript in the same way.
    throw UnsupportedError('Use named accessors on Result instead.');
  }

  @override
  Map<String, Object?> toPlainMap() => Map.of(_data);

  @override
  List<Object?> toPlainList() =>
      _columnNames.map((k) => _data[k]).toList();

  @override
  String toJson() => toPlainMap().toString();
}

/// Web implementation of [ResultSet].
final class WebResultSet implements ResultSet {
  WebResultSet(this._results);

  final List<Result> _results;
  var _consumed = false;

  void _checkConsumed() {
    if (_consumed) {
      throw StateError('ResultSet has already been consumed.');
    }
    _consumed = true;
  }

  @override
  Stream<Result> asStream() {
    _checkConsumed();
    return Stream.fromIterable(_results);
  }

  @override
  @experimental
  Stream<D> asTypedStream<D extends TypedDictionaryObject>() =>
      throw UnsupportedError('Typed results are not supported on web.');

  @override
  List<Result> allResults() {
    _checkConsumed();
    return _results;
  }

  @override
  @experimental
  List<D> allTypedResults<D extends TypedDictionaryObject>() =>
      throw UnsupportedError('Typed results are not supported on web.');
}
