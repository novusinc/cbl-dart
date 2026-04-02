import 'dart:async';

import '../bindings.dart';
import '../database/database_base.dart';
import '../fleece/containers.dart' show Doc;
import '../fleece/decoder.dart';
import '../fleece/dict_key.dart';
import '../fleece/encoder.dart';
import '../fleece/integration/integration.dart';
import '../support/utils.dart';
import 'common.dart';
import 'dictionary.dart';
import 'document.dart';

/// A [DocumentDelegate] that is used when a new [MutableDocument] is created,
/// until it is saved.
///
/// When a new [MutableDocument] is created there is no way to know into which
/// database it will be saved. Until that point this type of delegate is used.
/// This way there is no need to have one type of document for each database
/// implementation or have a factory create new documents.
final class NewDocumentDelegate implements DocumentDelegate {
  NewDocumentDelegate([String? id, Data? encodedProperties])
    : id = id ?? createUuid(),
      _encodedData = encodedProperties;

  NewDocumentDelegate.mutableCopy(NewDocumentDelegate delegate)
    : id = delegate.id,
      _encodedData = delegate._encodedData;

  @override
  final String id;

  @override
  String? get revisionId => null;

  @override
  int get sequence => 0;

  @override
  int get timestamp => 0;

  Data? _encodedData;

  @override
  Object? get encodedProperties => _encodedData;

  @override
  set encodedProperties(Object? value) => _encodedData = value as Data?;

  late MRoot _root;

  @override
  Dictionary createProperties(
    DelegateDocument document, {
    required bool isMutable,
  }) {
    assert(isMutable);

    if (_encodedData case final properties?) {
      // Usually a new document doesn't have properties, unless it is being
      // used to insert a document that was created remotely (meaning another
      // isolate or even process).
      _root = MRoot.fromContext(
        DocumentMContext(
          document,
          data: Doc.fromResultData(properties, FLTrust.trusted),
        ),
        isMutable: isMutable,
      );
    } else {
      _root = MRoot.fromNative(
        MutableDictionary(),
        context: DocumentMContext(document),
        isMutable: isMutable,
      );
    }

    return _root.asNative! as Dictionary;
  }

  @override
  FutureOr<Object> encodeProperties({
    bool saveExternalData = false,
    Object? database,
  }) {
    final root = _root;
    final db = database as DatabaseBase?;

    Data encode() => FleeceEncoder.fleece.encodeWith((encoder) {
      encoder.extraInfo = FleeceEncoderContext(
        database: db,
        encodeUnsavedBlobWithData: true,
      );
      root.encodeTo(encoder);
    });

    if (saveExternalData) {
      final saved = root.saveExternalData(db!);
      if (saved is Future<void>) {
        return saved.then((_) => encode());
      }
    }
    return encode();
  }

  @override
  DocumentDelegate toMutable() => NewDocumentDelegate.mutableCopy(this);
}

/// The context for [MCollection]s within a [DelegateDocument].
final class DocumentMContext implements DatabaseMContext {
  DocumentMContext(this.document, {this.data});

  /// The [DelegateDocument] to which [MCollection]s with this context belong
  /// to.
  final DelegateDocument document;

  @override
  final Object? data;

  @override
  DictKeys get dictKeys =>
      (_dictKeys ??= database?.dictKeys) ?? const UnoptimizingDictKeys();
  DictKeys? _dictKeys;

  @override
  SharedKeysTable get sharedKeysTable =>
      (_sharedKeysTable ??= database?.sharedKeysTable) ??
      const NoopSharedKeysTable();
  SharedKeysTable? _sharedKeysTable;

  @override
  final sharedStringsTable = SharedStringsTable();

  @override
  DatabaseBase? get database => document.database;
}
