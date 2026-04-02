// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'dart:async';
import 'dart:collection';

import '../database/collection.dart';
import '../database/database_base.dart';
import '../support/errors.dart';
import '../support/utils.dart';
import 'array.dart';
import 'blob.dart';
import 'dictionary.dart';
import 'fragment.dart';
import 'new_document_delegate.dart';
export 'new_document_delegate.dart'
    show DocumentMContext, NewDocumentDelegate;

/// A Couchbase Lite document.
///
/// The [Document] is immutable.
///
/// {@category Document}
abstract final class Document implements DictionaryInterface, Iterable<String> {
  /// The document’s id.
  String get id;

  /// The id representing the document’s revision.
  String? get revisionId;

  /// Sequence number of the document in the database.
  ///
  /// This indicates how recently the document has been changed: every time any
  /// document is updated, the database assigns it the next sequential sequence
  /// number. Thus, if a document’s sequence property changes that means it’s
  /// been changed (on-disk); and if one document’s sequence is greater than
  /// another’s, that means it was changed more recently.
  int get sequence;

  /// The document’s HLC-encoded timestamp.
  ///
  /// This is `0` if the document has not been saved yet.
  int get timestamp;

  /// The [Collection] this document belongs to.
  ///
  /// Returns `null` if the document has not been saved yet.
  Collection? get collection;

  /// Returns a mutable copy of the document.
  MutableDocument toMutable();

  /// Returns this document's properties as JSON.
  String toJson();
}

/// A mutable version of [Document].
///
/// {@category Document}
abstract final class MutableDocument
    implements Document, MutableDictionaryInterface {
  /// Creates a new [MutableDocument], optionally with a given [id] and
  /// initialized with [data].
  ///
  /// If no [id] is provided, a random UUID will be assigned.
  ///
  /// {@macro cbl.MutableArray.allowedValueTypes}
  factory MutableDocument(Map<String, Object?> data, {String? id}) =>
      MutableDelegateDocument(data, id: id);
}

/// An interface to abstract over the differences between the documents of the
/// different database implementations.
///
/// Each database backend (FFI, proxy, web) provides its own delegate
/// implementation. The delegate owns the property storage format — native
/// delegates use Fleece, web delegates can use plain Maps.
abstract interface class DocumentDelegate {
  /// The document's id.
  String get id;

  /// The document's revision id.
  String? get revisionId;

  /// The document's sequence number.
  int get sequence;

  /// The document's timestamp.
  int get timestamp;

  /// The document's encoded properties in a backend-specific format.
  Object? get encodedProperties;

  set encodedProperties(Object? value);

  /// Creates the property storage for this document.
  ///
  /// Native delegates return Fleece-backed [Dictionary]/[MutableDictionary].
  /// Web delegates can return Map-backed implementations.
  ///
  /// When [isMutable] is `true`, the returned value must be a
  /// [MutableDictionary].
  Dictionary createProperties(
    DelegateDocument document, {
    required bool isMutable,
  });

  /// Encodes this document's properties for persistence.
  ///
  /// Native delegates encode to Fleece binary format.
  /// Web delegates may encode to JSON or delegate to the JS API.
  ///
  /// If [saveExternalData] is `true`, external data (e.g., blobs) is saved
  /// before encoding.
  FutureOr<Object> encodeProperties({
    bool saveExternalData = false,
    Object? database,
  });

  /// Returns a copy of this delegate which can be used for a mutable document.
  DocumentDelegate toMutable();
}

final class DelegateDocument with IterableMixin<String> implements Document {
  DelegateDocument(DocumentDelegate delegate, {CollectionBase? collection})
    : _delegate = delegate,
      _collection = collection {
    _setupProperties();
  }

  DocumentDelegate get delegate => _delegate;
  DocumentDelegate _delegate;

  @override
  CollectionBase? get collection => _collection;
  CollectionBase? _collection;

  void setCollection(CollectionBase collection) {
    if (assertMatchingDatabase(database, collection.database, 'Document')) {
      _collection = collection;
    }
  }

  DatabaseBase? get database => collection?.database;

  void setDelegate(DocumentDelegate delegate, {bool updateProperties = true}) {
    if (_delegate == delegate) {
      return;
    }

    _delegate = delegate;

    if (updateProperties) {
      _setupProperties();
    }
  }

  void setEncodedProperties(Object value) {
    delegate.encodedProperties = value;
    _setupProperties();
  }

  FutureOr<Object> encodeProperties({bool saveExternalData = false}) =>
      delegate.encodeProperties(
        saveExternalData: saveExternalData,
        database: database,
      );

  FutureOr<void> updateEncodedProperties() => encodeProperties(
    saveExternalData: true,
  ).then((properties) => delegate.encodedProperties = properties);

  bool get _isMutable => false;
  String get _typeName => 'Document';

  void _setupProperties() {
    _properties = delegate.createProperties(this, isMutable: _isMutable);
  }

  late Dictionary _properties;

  @override
  String get id => _delegate.id;

  @override
  String? get revisionId => _delegate.revisionId;

  @override
  int get sequence => _delegate.sequence;

  @override
  int get timestamp => _delegate.timestamp;

  @override
  int get length => _properties.length;

  @override
  List<String> get keys => _properties.keys;

  @override
  T? value<T extends Object>(String key) => _properties.value(key);

  @override
  String? string(String key) => _properties.string(key);

  @override
  int integer(String key) => _properties.integer(key);

  @override
  double float(String key) => _properties.float(key);

  @override
  num? number(String key) => _properties.number(key);

  @override
  bool boolean(String key) => _properties.boolean(key);

  @override
  DateTime? date(String key) => _properties.date(key);

  @override
  Blob? blob(String key) => _properties.blob(key);

  @override
  Array? array(String key) => _properties.array(key);

  @override
  Dictionary? dictionary(String key) => _properties.dictionary(key);

  @override
  Fragment operator [](String key) => _properties[key];

  @override
  Map<String, Object?> toPlainMap() => _properties.toPlainMap();

  @override
  MutableDocument toMutable() => MutableDelegateDocument.fromDelegate(
    delegate.toMutable(),
    collection: collection,
  );

  @override
  String toJson() => _properties.toJson();

  @override
  Iterator<String> get iterator => _properties.iterator;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DelegateDocument &&
          collection == other.collection &&
          id == other.id &&
          _properties == other._properties;

  @override
  int get hashCode => collection.hashCode ^ id.hashCode ^ _properties.hashCode;

  @override
  String toString() =>
      '$_typeName('
      'id: $id, '
      'revisionId: $revisionId, '
      'sequence: $sequence, '
      'timestamp: $timestamp'
      ')';
}

final class MutableDelegateDocument extends DelegateDocument
    implements MutableDocument {
  MutableDelegateDocument(Map<String, Object?> data, {String? id})
    : this.fromDelegate(NewDocumentDelegate(id), data: data);

  MutableDelegateDocument.fromDelegate(
    super.delegate, {
    super.collection,
    Map<String, Object?> data = const {},
  }) {
    if (data.isNotEmpty) {
      setData(data);
    }
  }

  @override
  String get _typeName => 'MutableDocument';

  @override
  bool get _isMutable => true;

  late MutableDictionary _mutableProperties;

  @override
  void _setupProperties() {
    super._setupProperties();
    _mutableProperties = _properties as MutableDictionary;
  }

  @override
  void setValue(Object? value, {required String key}) =>
      _mutableProperties.setValue(value, key: key);

  @override
  void setString(String? value, {required String key}) =>
      _mutableProperties.setString(value, key: key);

  @override
  void setInteger(int value, {required String key}) =>
      _mutableProperties.setInteger(value, key: key);

  @override
  void setFloat(double value, {required String key}) =>
      _mutableProperties.setFloat(value, key: key);

  @override
  void setNumber(num? value, {required String key}) =>
      _mutableProperties.setNumber(value, key: key);

  @override
  void setBoolean(bool value, {required String key}) =>
      _mutableProperties.setBoolean(value, key: key);

  @override
  void setDate(DateTime? value, {required String key}) =>
      _mutableProperties.setDate(value, key: key);

  @override
  void setBlob(Blob? value, {required String key}) =>
      _mutableProperties.setBlob(value, key: key);

  @override
  void setArray(Array? value, {required String key}) =>
      _mutableProperties.setArray(value, key: key);

  @override
  void setDictionary(Dictionary? value, {required String key}) =>
      _mutableProperties.setDictionary(value, key: key);

  @override
  void setData(Map<String, Object?> data) => _mutableProperties.setData(data);

  @override
  void removeValue(String key) => _mutableProperties.removeValue(key);

  @override
  MutableArray? array(String key) => _mutableProperties.array(key);

  @override
  MutableDictionary? dictionary(String key) =>
      _mutableProperties.dictionary(key);

  @override
  MutableFragment operator [](String key) => _mutableProperties[key];

  @override
  MutableDocument toMutable() => MutableDelegateDocument.fromDelegate(
    delegate.toMutable(),
    collection: collection,
    // We make a deep copy of the properties, to include modifications of
    // this document, which have not been synced with the delegate, in the
    // copy.
    data: toPlainMap(),
  );
}
