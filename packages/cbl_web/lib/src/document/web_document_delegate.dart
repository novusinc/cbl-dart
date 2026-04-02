import 'dart:async';
import 'dart:convert';

import 'package:cbl/cbl.dart';
import 'package:cbl/cbl_backend.dart';

import 'map_dictionary.dart';

/// A [DocumentDelegate] backed by plain Dart [Map]s.
///
/// Used by the web backend to create and manage documents without Fleece or
/// dart:ffi. Property storage uses [MapDictionary]/[MapMutableDictionary].
final class WebDocumentDelegate implements DocumentDelegate {
  WebDocumentDelegate({
    required this.id,
    this.revisionId,
    this.sequence = 0,
    this.timestamp = 0,
    Map<String, Object?> data = const {},
  }) : _data = data;

  @override
  final String id;

  @override
  final String? revisionId;

  @override
  final int sequence;

  @override
  final int timestamp;

  final Map<String, Object?> _data;

  @override
  Object? encodedProperties;

  @override
  Dictionary createProperties(
    DelegateDocument document, {
    required bool isMutable,
  }) =>
      isMutable
          ? MapMutableDictionary(Map.of(_data))
          : MapDictionary(_data);

  @override
  FutureOr<Object> encodeProperties({
    bool saveExternalData = false,
    Object? database,
  }) =>
      jsonEncode(_data);

  @override
  DocumentDelegate toMutable() => WebDocumentDelegate(
    id: id,
    revisionId: revisionId,
    sequence: sequence,
    timestamp: timestamp,
    data: Map.of(_data),
  );
}
