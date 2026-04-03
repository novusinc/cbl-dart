import 'dart:collection';
import 'dart:convert' show jsonEncode;

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart' show ResultInterfaceMixin;

import '../document/map_array.dart';
import '../document/map_dictionary.dart';

/// Web implementation of [Result] backed by a plain Dart [Map].
///
/// Uses [ResultInterfaceMixin] for all typed getters, sharing the same
/// dispatch logic (int → array, String → dictionary) as the native impl.
final class WebResult
    with IterableMixin<String>, ResultInterfaceMixin
    implements Result {
  WebResult(this._data, this._columnNames);

  final Map<String, Object?> _data;
  final List<String> _columnNames;

  late final MapArray _array = MapArray(
    _columnNames.map((k) => _data[k]).toList(),
  );
  late final MapDictionary _dict = MapDictionary(_data);

  @override
  ArrayInterface get resultArray => _array;

  @override
  DictionaryInterface get resultDictionary => _dict;

  @override
  int get length => _columnNames.length;

  @override
  List<String> get keys => _columnNames;

  @override
  Iterator<String> get iterator => _columnNames.iterator;

  @override
  String toJson() => jsonEncode(toPlainMap());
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
  Stream<D> asTypedStream<D extends TypedDictionaryObject>() =>
      throw UnsupportedError('Typed results are not supported on web.');

  @override
  List<Result> allResults() {
    _checkConsumed();
    return _results;
  }

  @override
  List<D> allTypedResults<D extends TypedDictionaryObject>() =>
      throw UnsupportedError('Typed results are not supported on web.');
}
