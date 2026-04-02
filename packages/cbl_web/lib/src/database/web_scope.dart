import 'package:cbl/cbl.dart';

/// Web implementation of [AsyncScope].
///
/// Only the default scope is supported by Couchbase Lite for JavaScript.
final class WebScope implements AsyncScope {
  WebScope(this._name, this._getCollection);

  final String _name;
  final Future<AsyncCollection?> Function(String name) _getCollection;

  @override
  String get name => _name;

  @override
  Future<List<AsyncCollection>> get collections async {
    // CBL-JS only supports the default collection in the default scope.
    final defaultCol = await _getCollection(Collection.defaultName);
    return defaultCol != null ? [defaultCol] : [];
  }

  @override
  Future<AsyncCollection?> collection(String name) => _getCollection(name);
}
