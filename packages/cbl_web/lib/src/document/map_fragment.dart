import 'package:cbl/cbl.dart';

import 'map_array.dart';
import 'map_dictionary.dart';

/// A simple [Fragment] backed by a plain Dart value.
class MapFragment implements Fragment {
  MapFragment(this._value);

  final Object? _value;

  @override
  T? valueAs<T extends Object>() => _value is T ? _value as T : null;

  @override
  Object? get value => _value;

  @override
  String? get string {
    final v = _value;
    return v is String ? v : null;
  }

  @override
  int get integer {
    final v = _value;
    if (v is num) return v.toInt();
    return 0;
  }

  @override
  double get float {
    final v = _value;
    if (v is num) return v.toDouble();
    return 0.0;
  }

  @override
  num? get number {
    final v = _value;
    return v is num ? v : null;
  }

  @override
  bool get boolean {
    final v = _value;
    if (v is bool) return v;
    if (v is num) return v.toInt() != 0;
    return false;
  }

  @override
  DateTime? get date {
    final v = _value;
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  @override
  Blob? get blob => _value is Blob ? _value as Blob : null;

  @override
  Array? get array {
    final v = _value;
    if (v is Array) return v;
    if (v is List<Object?>) return MapArray(v);
    return null;
  }

  @override
  Dictionary? get dictionary {
    final v = _value;
    if (v is Dictionary) return v;
    if (v is Map<String, Object?>) return MapDictionary(v);
    return null;
  }

  @override
  bool get exists => _value != null;

  @override
  Fragment operator [](Object indexOrKey) {
    if (indexOrKey is int) {
      final arr = array;
      if (arr != null && indexOrKey < arr.length) return arr[indexOrKey];
    }
    if (indexOrKey is String) {
      final dict = dictionary;
      if (dict != null) return dict[indexOrKey];
    }
    return MapFragment(null);
  }
}

/// A [MutableFragment] backed by a dictionary key.
class MapMutableFragment extends MapFragment implements MutableFragment {
  MapMutableFragment(this._map, this._key) : super(_map[_key]);

  final Map<String, Object?> _map;
  final String _key;

  @override
  set value(Object? value) => _map[_key] = value;

  @override
  set string(String? value) => _map[_key] = value;

  @override
  set integer(int value) => _map[_key] = value;

  @override
  set float(double value) => _map[_key] = value;

  @override
  set number(num? value) => _map[_key] = value;

  @override
  set boolean(bool value) => _map[_key] = value;

  @override
  set date(DateTime? value) => _map[_key] = value?.toIso8601String();

  @override
  set blob(Blob? value) => _map[_key] = value;

  @override
  set array(Array? value) => _map[_key] = value;

  @override
  set dictionary(Dictionary? value) => _map[_key] = value;

  @override
  MutableArray? get array {
    final v = _map[_key];
    if (v is MutableArray) return v;
    if (v is Array) {
      final mutable = v.toMutable();
      _map[_key] = mutable;
      return mutable;
    }
    if (v is List<Object?>) {
      final mutable = MapMutableArray(List.of(v));
      _map[_key] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableDictionary? get dictionary {
    final v = _map[_key];
    if (v is MutableDictionary) return v;
    if (v is Dictionary) {
      final mutable = v.toMutable();
      _map[_key] = mutable;
      return mutable;
    }
    if (v is Map<String, Object?>) {
      final mutable = MapMutableDictionary(Map.of(v));
      _map[_key] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableFragment operator [](Object indexOrKey) {
    if (indexOrKey is String) {
      final dict = dictionary;
      if (dict != null) {
        return dict[indexOrKey];
      }
    }
    if (indexOrKey is int) {
      final arr = array;
      if (arr != null && indexOrKey >= 0 && indexOrKey < arr.length) {
        final value = arr.value(indexOrKey);
        return MapMutableFragment({'_': value}, '_');
      }
    }
    // Return an empty fragment for out-of-range or missing paths.
    return MapMutableFragment({'_': null}, '_');
  }
}

/// A [MutableFragment] backed by an array index.
class MapMutableIndexedFragment extends MapFragment
    implements MutableFragment {
  MapMutableIndexedFragment(this._list, this._index) : super(_list[_index]);

  final List<Object?> _list;
  final int _index;

  @override
  set value(Object? value) => _list[_index] = value;

  @override
  set string(String? value) => _list[_index] = value;

  @override
  set integer(int value) => _list[_index] = value;

  @override
  set float(double value) => _list[_index] = value;

  @override
  set number(num? value) => _list[_index] = value;

  @override
  set boolean(bool value) => _list[_index] = value;

  @override
  set date(DateTime? value) => _list[_index] = value?.toIso8601String();

  @override
  set blob(Blob? value) => _list[_index] = value;

  @override
  set array(Array? value) => _list[_index] = value;

  @override
  set dictionary(Dictionary? value) => _list[_index] = value;

  @override
  MutableArray? get array {
    final v = _list[_index];
    if (v is MutableArray) return v;
    if (v is Array) {
      final mutable = v.toMutable();
      _list[_index] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableDictionary? get dictionary {
    final v = _list[_index];
    if (v is MutableDictionary) return v;
    if (v is Dictionary) {
      final mutable = v.toMutable();
      _list[_index] = mutable;
      return mutable;
    }
    return null;
  }

  @override
  MutableFragment operator [](Object indexOrKey) =>
      MapMutableIndexedFragment([null], 0);
}
