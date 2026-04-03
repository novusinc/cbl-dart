import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import '../bindings/cbl_js_blob.dart';

/// Extension to convert JS Promise to Dart Future
extension JSPromiseExtension<T extends JSAny?> on JSPromise<T> {
  /// Converts this Promise to a Dart Future
  Future<T> get toDartFuture => toDart;
}

/// Extension to convert JSString to Dart String
extension JSStringExtension on JSString {
  /// Converts this JSString to a Dart String
  String get toDartString => toDart;
}

/// Extension to convert JSNumber to Dart types
extension JSNumberExtension on JSNumber {
  /// Converts this JSNumber to a Dart int
  int get toDartInt => toDartNum.toInt();
  
  /// Converts this JSNumber to a Dart double
  double get toDartNum => toDartDouble;
}

/// Extension to convert JSBoolean to Dart bool
extension JSBooleanExtension on JSBoolean {
  /// Converts this JSBoolean to a Dart bool
  bool get toDartBool => toDart;
}

/// Extension to convert JSArray to Dart List
extension JSArrayExtension<T extends JSAny?> on JSArray<T> {
  /// Converts this JSArray to a Dart List
  List<JSAny?> get toDartList => toDart;
}

/// Extension to convert JSArrayBuffer to Dart Uint8List
extension JSArrayBufferExtension on JSArrayBuffer {
  /// Converts this JSArrayBuffer to a Dart Uint8List
  Uint8List asUint8List() => toDart.asUint8List();
}

/// Converts a Dart Map to a JS Object
///
/// SECURITY: Uses js_interop_unsafe.setProperty() because map keys are
/// determined at runtime. This is the intended use case for unsafe operations.
/// Safe because:
/// 1. Keys are from Dart Map (not arbitrary JS input)
/// 2. Values are converted through controlled _dartToJS()
/// 3. No reflection or eval involved
JSObject dartMapToJSObject(Map<String, Object?> map) {
  final obj = JSObject();
  for (final entry in map.entries) {
    final value = _dartToJS(entry.value);
    obj.setProperty(entry.key.toJS, value);
  }
  return obj;
}

/// Converts a JS Object to a Dart Map
///
/// SECURITY: Uses js_interop_unsafe.getProperty() for reading object properties.
/// Safe because:
/// 1. Only reading, not modifying
/// 2. Keys obtained via Object.keys() (trusted source)
/// 3. Values passed through type-safe _jsToDart() converter
/// 4. No eval or arbitrary code execution
Map<String, Object?> jsObjectToDartMap(JSObject obj) {
  final result = <String, Object?>{};
  final keys = objectKeys(obj);
  
  for (final key in keys.toDart) {
    final jsKey = key as JSString;
    final keyStr = jsKey.toDartString;
    final value = obj.getProperty(jsKey);
    result[keyStr] = _jsToDart(value);
  }
  
  return result;
}

/// Converts a Dart List to a JS Array
///
/// SECURITY: Uses js_interop_unsafe.setProperty() for array index access.
/// Safe because:
/// 1. Indices are numeric and controlled
/// 2. Values converted through type-safe _dartToJS()
/// 3. Standard JS array construction pattern
JSArray<T> dartListToJSArray<T extends JSAny?>(List<Object?> list) {
  final array = JSArray<T>();
  final obj = array as JSObject;
  for (var i = 0; i < list.length; i++) {
    obj.setProperty(i.toJS, _dartToJS(list[i]) as T);
  }
  return array;
}

/// Converts a JS Array to a Dart List of dynamic values
///
/// SECURITY: Uses js_interop_unsafe.getProperty() for array access.
/// Safe because:
/// 1. Only reading array elements
/// 2. Indices are numeric and bounded by array length
/// 3. Values passed through type-safe _jsToDart()
List<Object?> jsArrayToDartList(JSArray<JSAny?> array) {
  final result = <Object?>[];
  final obj = array as JSObject;
  final lengthValue = obj.getProperty<JSAny?>('length'.toJS);
  if (lengthValue == null || !lengthValue.typeofEquals('number')) {
    return result;
  }
  final length = (lengthValue as JSNumber).toDartInt;

  for (var i = 0; i < length; i++) {
    final value = obj.getProperty<JSAny?>(i.toJS);
    result.add(_jsToDart(value));
  }

  return result;
}

/// Gets the keys of a JS Object.
@JS('Object.keys')
external JSArray<JSAny> objectKeys(JSObject obj);

/// Converts any JS iterable (Array, Set, Map keys iterator, etc.) to an Array.
///
/// Used to iterate JS `Set<string>` (e.g. `Query.parameterNames`) and JS
/// `Map` key iterators (e.g. `CollectionChange`) which cannot be consumed
/// directly as `JSArray`.
@JS('Array.from')
external JSArray<JSAny> jsArrayFrom(JSAny iterable);

/// Converts a Dart value to JS value
JSAny? _dartToJS(Object? value) {
  if (value == null) {
    return null;
  } else if (value is String) {
    return value.toJS;
  } else if (value is int) {
    return value.toJS;
  } else if (value is double) {
    return value.toJS;
  } else if (value is bool) {
    return value.toJS;
  } else if (value is Map<String, Object?>) {
    return dartMapToJSObject(value);
  } else if (value is List) {
    return dartListToJSArray(value);
  } else if (value is Uint8List) {
    return value.toJS;
  } else if (value is DateTime) {
    return value.toIso8601String().toJS;
  } else {
    throw ArgumentError(
      'Cannot convert ${value.runtimeType} to JS. '
      'Supported types: null, String, int, double, bool, DateTime, '
      'Map<String, Object?>, List, Uint8List.',
    );
  }
}

/// Converts a JS value to Dart value
Object? _jsToDart(JSAny? value) {
  if (value == null) {
    return null;
  }
  
  if (value.typeofEquals('string')) {
    return (value as JSString).toDartString;
  }
  
  if (value.typeofEquals('number')) {
    final doubleVal = (value as JSNumber).toDartDouble;
    // Preserve NaN and Infinity as doubles.
    if (doubleVal.isNaN || doubleVal.isInfinite) {
      return doubleVal;
    }
    // Return int if it's a safe whole number.
    final intVal = doubleVal.toInt();
    if (doubleVal == intVal && intVal.abs() < 0x20000000000000) {
      return intVal;
    }
    return doubleVal;
  }
  
  if (value.typeofEquals('boolean')) {
    return (value as JSBoolean).toDartBool;
  }
  
  if (value.typeofEquals('object')) {
    final obj = value as JSObject;
    
    // Check if it's an array
    if (_isArray(obj)) {
      return jsArrayToDartList(obj as JSArray<JSAny?>);
    }
    
    // Check if it's a Blob
    if (_isBlob(obj)) {
      // Return the JSBlob as-is for later processing
      return obj as JSBlob;
    }
    
    // Check if it's an ArrayBuffer
    if (_isArrayBuffer(obj)) {
      return (obj as JSArrayBuffer).toDart.asUint8List();
    }
    
    // Otherwise, treat as a plain object
    return jsObjectToDartMap(obj);
  }
  
  if (value.typeofEquals('undefined')) {
    return null;
  }
  
  // For undefined or other types, return null
  return null;
}

/// Checks if a JS value is an Array
@JS('Array.isArray')
external JSBoolean _isArrayJS(JSAny value);

bool _isArray(JSObject obj) => _isArrayJS(obj).toDartBool;

/// SECURITY: Blob type detection.
///
/// Uses instanceOfString from js_interop_unsafe. This is safe because:
/// 1. 'Blob' is a well-known browser API type, not user input
/// 2. Only checking type, not executing code
/// 3. Used for converting data, not for access control decisions
bool _isBlob(JSObject obj) => obj.instanceOfString('Blob');

/// SECURITY: ArrayBuffer type detection.  
///
/// Safe for same reasons as _isBlob.
bool _isArrayBuffer(JSObject obj) => obj.instanceOfString('ArrayBuffer');
