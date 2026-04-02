import 'dart:async';
import 'dart:ffi';

import '../bindings.dart';
import '../database/database_base.dart';
import '../fleece/containers.dart' as fl;
import '../fleece/containers.dart';
import '../fleece/encoder.dart';
import '../fleece/integration/integration.dart';
import '../support/native_object.dart';
import 'common.dart';
import 'dictionary.dart';
import 'document.dart';

final class FfiDocumentDelegate implements DocumentDelegate, Finalizable {
  FfiDocumentDelegate.fromPointer(this.pointer, {bool adopt = false}) {
    bindCBLRefCountedToDartObject(this, pointer: pointer, adopt: adopt);
  }

  FfiDocumentDelegate.create([String? id])
    : this.fromPointer(
        MutableDocumentBindings.createWithID(id).cast(),
        adopt: true,
      );

  factory FfiDocumentDelegate.mutableCopy(FfiDocumentDelegate delegate) =>
      FfiDocumentDelegate.fromPointer(
        MutableDocumentBindings.mutableCopy(delegate.pointer).cast(),
        adopt: true,
      );

  final Pointer<CBLDocument> pointer;

  late MRoot _root;

  @override
  String get id => DocumentBindings.id(pointer);

  @override
  String? get revisionId => DocumentBindings.revisionId(pointer);

  @override
  int get sequence => DocumentBindings.sequence(pointer);

  @override
  int get timestamp => DocumentBindings.timestamp(pointer);

  @override
  Object? get encodedProperties =>
      _encodedProperties ??= _readEncodedProperties();
  Data? _encodedProperties;

  fl.Dict get propertiesDict =>
      fl.Dict.fromPointer(DocumentBindings.properties(pointer));

  @override
  set encodedProperties(Object? value) {
    _writeEncodedProperties(value! as Data);
    _encodedProperties = value as Data;
  }

  @override
  Dictionary createProperties(
    DelegateDocument document, {
    required bool isMutable,
  }) {
    _root = MRoot.fromContext(
      DocumentMContext(
        document,
        data: Value.fromPointer(DocumentBindings.properties(pointer).cast()),
      ),
      isMutable: isMutable,
    );
    return _root.asNative! as Dictionary;
  }

  @override
  FutureOr<Object> encodeProperties({
    bool saveExternalData = false,
    Object? database,
  }) {
    final db = database as DatabaseBase?;

    Data encode() => FleeceEncoder.fleece.encodeWith((encoder) {
      encoder.extraInfo = FleeceEncoderContext(
        database: db,
        encodeUnsavedBlobWithData: true,
      );
      _root.encodeTo(encoder);
    });

    if (saveExternalData) {
      final saved = _root.saveExternalData(db!);
      if (saved is Future<void>) {
        return saved.then((_) => encode());
      }
    }
    return encode();
  }

  Data _readEncodedProperties() => FleeceEncoder.fleece.encodeWith((encoder) {
    encoder.writeValue(DocumentBindings.properties(pointer).cast());
  });

  void _writeEncodedProperties(Data value) {
    final doc = fl.Doc.fromResultData(value, FLTrust.trusted);
    final dict = fl.MutableDict.mutableCopy(doc.root.asDict!);
    MutableDocumentBindings.setProperties(pointer.cast(), dict.pointer.cast());
  }

  @override
  DocumentDelegate toMutable() => FfiDocumentDelegate.mutableCopy(this);
}
