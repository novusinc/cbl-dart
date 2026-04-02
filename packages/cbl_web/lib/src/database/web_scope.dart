import 'package:cbl/cbl.dart';

/// Web implementation of [AsyncScope].
///
/// Only the default scope is supported by Couchbase Lite for JavaScript.
final class WebScope implements AsyncScope {
  WebScope(this._name, this._getCollection, this._getCollections);

  final String _name;
  final Future<AsyncCollection?> Function(String name) _getCollection;
  final Future<List<AsyncCollection>> Function() _getCollections;

  @override
  String get name => _name;

  @override
  Future<List<AsyncCollection>> get collections => _getCollections();

  @override
  Future<AsyncCollection?> collection(String name) => _getCollection(name);
}
