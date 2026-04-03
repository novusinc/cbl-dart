// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'dart:collection';

import '../document.dart';
import '../document/array.dart';
import '../document/common.dart';
import '../document/dictionary.dart';
import '../fleece/containers.dart' as fl;
import '../fleece/encoder.dart';
import '../fleece/integration/integration.dart';
import 'result_set.dart';

/// A single row in a [ResultSet].
///
/// The name of a column is determined by the first applicable rule of the
/// following rules:
///
/// 1. The alias name of an aliased column.
/// 2. The last component of a property expression. Functions for example, are
///    **not** property expressions.
/// 3. A generated key of the format `$1`, `$2`, `$3`, ... The number after `$`
///    corresponds to the position of the column among the rest of the unnamed
///    columns and starts at `1`.
///
/// This class is intentionally not `final` so that platform-specific backends
/// (e.g., `cbl_web`) can provide alternative result implementations. The
/// concrete Fleece-backed implementation ([ResultImpl]) remains `final`.
///
/// {@category Query}
abstract class Result
    implements Iterable<String>, ArrayInterface, DictionaryInterface {
  /// The number of column in this result.
  @override
  int get length;

  /// The names of the columns in this result.
  @override
  List<String> get keys;

  /// Returns the column at the given [nameOrIndex].
  ///
  /// Returns `null` if the column is `null`.
  ///
  /// Throws a [RangeError] if [nameOrIndex] is out of range.
  T? value<T extends Object>(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a [String].
  ///
  /// {@template cbl.Result.typedNullableGetter}
  /// Returns `null` if the value is not of the expected type or it is `null`.
  ///
  /// Throws a [RangeError] if the [nameOrIndex] is out of range.
  /// {@endtemplate}
  String? string(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as an integer number.
  ///
  /// {@template cbl.Result.typedDefaultedGetter}
  /// Returns a default value (integer: `0`, double: `0.0`, boolean: `false`) if
  /// the column is not of the expected type or is `null`.
  ///
  /// Throws a [RangeError] if the [nameOrIndex] is out of range.
  /// {@endtemplate}
  int integer(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a floating point number.
  ///
  /// {@macro cbl.Result.typedDefaultedGetter}
  double float(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a [num].
  ///
  /// {@macro cbl.Result.typedNullableGetter}
  num? number(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a [bool].
  ///
  /// {@macro cbl.Result.typedDefaultedGetter}
  bool boolean(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a [DateTime].
  ///
  /// {@macro cbl.Result.typedNullableGetter}
  DateTime? date(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a [Blob].
  ///
  /// {@macro cbl.Result.typedNullableGetter}
  Blob? blob(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as an [Array].
  ///
  /// {@macro cbl.Result.typedNullableGetter}
  Array? array(Object nameOrIndex);

  /// Returns the column at the given [nameOrIndex] as a [Dictionary].
  ///
  /// {@macro cbl.Result.typedNullableGetter}
  Dictionary? dictionary(Object nameOrIndex);

  /// Returns whether a column with the given [nameOrIndex] exists in this
  /// result.
  @override
  bool contains(Object? nameOrIndex);

  /// Returns a [Fragment] for the column at the given [nameOrIndex].
  Fragment operator [](Object nameOrIndex);

  /// Returns a JSON string which contains a dictionary of the named columns of
  /// this result.
  String toJson();
}

/// Mixin that provides all typed Result getters by dispatching to an
/// internal [ArrayInterface] (for index access) and [DictionaryInterface]
/// (for name access). Both native and web Result classes can use this.
mixin ResultInterfaceMixin implements Result {
  /// The array backing index-based access.
  ArrayInterface get resultArray;

  /// The dictionary backing name-based access.
  DictionaryInterface get resultDictionary;

  void _checkNameOrIndex(Object? nameOrIndex) {
    if (!(nameOrIndex is int || nameOrIndex is String)) {
      throw ArgumentError.value(
        nameOrIndex,
        'nameOrIndex',
        'must be a String or int',
      );
    }
  }

  @override
  T? value<T extends Object>(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.value(nameOrIndex);
    return resultDictionary.value(nameOrIndex as String);
  }

  @override
  String? string(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.string(nameOrIndex);
    return resultDictionary.string(nameOrIndex as String);
  }

  @override
  int integer(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.integer(nameOrIndex);
    return resultDictionary.integer(nameOrIndex as String);
  }

  @override
  double float(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.float(nameOrIndex);
    return resultDictionary.float(nameOrIndex as String);
  }

  @override
  num? number(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.number(nameOrIndex);
    return resultDictionary.number(nameOrIndex as String);
  }

  @override
  bool boolean(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.boolean(nameOrIndex);
    return resultDictionary.boolean(nameOrIndex as String);
  }

  @override
  DateTime? date(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.date(nameOrIndex);
    return resultDictionary.date(nameOrIndex as String);
  }

  @override
  Blob? blob(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.blob(nameOrIndex);
    return resultDictionary.blob(nameOrIndex as String);
  }

  @override
  Array? array(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray.array(nameOrIndex);
    return resultDictionary.array(nameOrIndex as String);
  }

  @override
  Dictionary? dictionary(Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) {
      return resultArray.dictionary(nameOrIndex);
    }
    return resultDictionary.dictionary(nameOrIndex as String);
  }

  @override
  // ignore: avoid_renaming_method_parameters
  bool contains(Object? nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) {
      return nameOrIndex >= 0 && nameOrIndex < length;
    }
    return keys.contains(nameOrIndex);
  }

  @override
  Fragment operator [](Object nameOrIndex) {
    _checkNameOrIndex(nameOrIndex);
    if (nameOrIndex is int) return resultArray[nameOrIndex];
    return resultDictionary[nameOrIndex as String];
  }

  @override
  List<Object?> toPlainList() => resultArray.toPlainList();

  @override
  Map<String, Object?> toPlainMap() => resultDictionary.toPlainMap();
}

final class ResultImpl
    with IterableMixin<String>, ResultInterfaceMixin
    implements Result {
  /// Creates a result from a fleece [array] of the column values.
  ///
  /// The [context] can be shared with other [Result]s, if it is guaranteed that
  /// all results are from the same chunk of encoded Fleece data.
  ResultImpl({
    required DatabaseMContext context,
    required List<String> columnNames,
    required this.columnValues,
  }) : _context = context,
       _columnNames = columnNames;

  final DatabaseMContext _context;
  final List<String> _columnNames;
  final fl.Array columnValues;

  late final ArrayImpl _array = _createArray();
  late final DictionaryImpl _dictionary = _createDictionary();

  @override
  ArrayInterface get resultArray => _array;

  @override
  DictionaryInterface get resultDictionary => _dictionary;

  Dictionary get asDictionary => _dictionary;

  @override
  int get length => _columnNames.length;

  @override
  Iterator<String> get iterator => _columnNames.iterator;

  @override
  List<String> get keys => _columnNames;

  @override
  String toJson() =>
      FleeceEncoder.json.encodeWith(_dictionary.encodeTo).toDartString();

  ArrayImpl _createArray() {
    final root = MRoot.fromContext(
      DatabaseMContext.from(
        _context,
        data: fl.Value.fromPointer(columnValues.pointer),
      ),
      isMutable: false,
    );

    // ignore: cast_nullable_to_non_nullable
    return root.asNative as ArrayImpl;
  }

  DictionaryImpl _createDictionary() {
    final dictionary = MutableDictionary() as MutableDictionaryImpl;
    for (var i = 0; i < _columnNames.length; i++) {
      dictionary.setValue(_array.value(i), key: _columnNames[i]);
    }
    return dictionary;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultImpl &&
          runtimeType == other.runtimeType &&
          _dictionary == other._dictionary;

  @override
  int get hashCode => _dictionary.hashCode;

  @override
  String toString() => [
    'Result(',
    [
      for (final columnName in this)
        '$columnName: ${_dictionary.value(columnName)}',
    ].join(', '),
    ')',
  ].join();
}
