import 'dart:async';

import '../bindings.dart';
import '../database/database_base.dart';
import '../database/proxy_database.dart';
import '../fleece/containers.dart';
import '../fleece/encoder.dart';
import '../fleece/integration/root.dart';
import '../service/cbl_service_api.dart';
import '../service/proxy_object.dart';
import 'common.dart';
import 'dictionary.dart';
import 'document.dart';

final class ProxyDocumentDelegate
    with ProxyObjectMixin
    implements DocumentDelegate {
  ProxyDocumentDelegate.fromState(
    DocumentState state, {
    ProxyDatabase? database,
    bool bindToProxiedDocument = true,
  }) : assert(state.properties != null),
       id = state.docId,
       _revisionId = state.revisionId,
       _sequence = state.sequence,
       _timestamp = state.timestamp,
       _encodedData = state.properties?.encodedValue,
       _propertiesDict = state.properties?.value.asDict {
    if (bindToProxiedDocument) {
      _bindToProxiedDocument(database!, state);
    }
  }

  ProxyDocumentDelegate.fromDelegate(DocumentDelegate delegate)
    : id = delegate.id,
      _revisionId = delegate.revisionId,
      _sequence = delegate.sequence,
      _timestamp = delegate.timestamp,
      _encodedData = delegate.encodedProperties as Data?,
      _propertiesDict = delegate is ProxyDocumentDelegate
          ? delegate._propertiesDict
          : null;

  ProxyDocumentDelegate? _source;

  late MRoot _root;

  @override
  final String id;

  @override
  String? get revisionId => _revisionId;
  String? _revisionId;

  @override
  int get sequence => _sequence;
  int _sequence;

  @override
  int get timestamp => _timestamp;
  int _timestamp;

  Data? _encodedData;

  @override
  Object? get encodedProperties => _encodedData;

  @override
  set encodedProperties(Object? value) => _encodedData = value as Data?;

  final Dict? _propertiesDict;

  @override
  Dictionary createProperties(
    DelegateDocument document, {
    required bool isMutable,
  }) {
    if (_propertiesDict case final dict?) {
      _root = MRoot.fromContext(
        DocumentMContext(document, data: Value.fromPointer(dict.pointer)),
        isMutable: isMutable,
      );
    } else {
      _root = MRoot.fromContext(
        DocumentMContext(
          document,
          data: Doc.fromResultData(_encodedData!, FLTrust.trusted),
        ),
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

  @override
  DocumentDelegate toMutable() {
    assert(
      revisionId == null ||
          objectId != null ||
          (_source != null && _source!.objectId != null),
    );
    return ProxyDocumentDelegate.fromDelegate(this).._source = _source ?? this;
  }

  void updateMetadata(DocumentState state, {required ProxyDatabase? database}) {
    assert(state.id != null);
    assert(state.docId == id);

    if (objectId == null) {
      _bindToProxiedDocument(database!, state);
      _source = null;
    }

    _revisionId = state.revisionId;
    _sequence = state.sequence;
    _timestamp = state.timestamp;
  }

  DocumentState getState({bool withProperties = true}) => DocumentState(
    id: objectId,
    sourceId: _source?.objectId,
    docId: id,
    revisionId: revisionId,
    sequence: sequence,
    timestamp: timestamp,
    properties: withProperties
        ? SendableValue.fromEncodedValue(_encodedData!)
        : null,
  );

  void _bindToProxiedDocument(ProxyDatabase database, DocumentState state) =>
      bindToTargetObject(database.channel, state.id!);
}
