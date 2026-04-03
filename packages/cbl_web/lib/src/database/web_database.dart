import 'dart:async';
import 'dart:js_interop';

import 'package:cbl/cbl.dart';

import '../bindings/cbl_js_bindings.dart';
import '../query/web_query.dart';
import '../support/js_interop_utils.dart';
import '../support/web_errors.dart';
import 'web_collection.dart';
import 'web_scope.dart';

/// Web implementation of [AsyncDatabase] backed by a JS Database.
///
/// CBL-JS requires collections and indexes to be declared at open time in the
/// [DatabaseConfig]. This class tracks collection/index declarations and
/// includes them when opening the database.
final class WebDatabase implements AsyncDatabase {
  WebDatabase._(
    this._jsDatabase,
    this._name,
    this._config,
    this._collectionIndexes,
  );

  final JSDatabase _jsDatabase;
  final String _name;
  final DatabaseConfiguration _config;
  var _isClosed = false;

  /// Tracks indexes declared per collection. CBL-JS requires indexes to be
  /// specified at database open time, so we store them for re-opens and
  /// for the initial open call.
  ///
  /// Keys are collection names, values are lists of index definitions.
  final Map<String, List<String>> _collectionIndexes;

  /// Opens a database with the given [name] and [config].
  ///
  /// An optional [collections] map declares collection names and their
  /// property-path indexes. CBL-JS requires these at open time.
  /// If omitted, only the `_default` collection is declared.
  static Future<WebDatabase> open(
    String name, [
    DatabaseConfiguration? config,
    Map<String, List<String>>? collections,
  ]) async {
    final dbConfig = config ?? DatabaseConfiguration();
    final collectionIndexes = collections ?? {};

    // CBL-JS DatabaseConfig requires `name`, `version`, and `collections`.
    final jsConfigMap = <String, Object?>{
      'name': name,
      'version': 1,
      if (dbConfig.encryptionKey != null)
        'password': dbConfig.encryptionKey.toString(),
    };

    // Always include 'collections' — it is required by CBL-JS even if empty.
    // CBL-JS format: { collections: { collName: { indexes: [...] } } }
    final jsCollections = <String, Object?>{};
    for (final entry in collectionIndexes.entries) {
      jsCollections[entry.key] = {'indexes': entry.value};
    }
    jsConfigMap['collections'] = jsCollections;

    final jsConfig = dartMapToJSObject(jsConfigMap);
    final jsDb = await JSDatabase.open(jsConfig).toDartSafe();
    final db = WebDatabase._(jsDb, name, dbConfig, collectionIndexes);
    WebDatabaseRegistry.register(db);
    return db;
  }

  /// Deletes a database by name.
  static Future<void> remove(String name, {String? directory}) async {
    await JSDatabase.delete(name.toJS).toDartSafe();
  }

  /// Checks whether a database exists.
  static Future<bool> exists(String name, {String? directory}) async {
    // The JS API does not have a direct "exists" check.
    // Try to open and immediately close the database.
    try {
      final db = await open(name);
      await db.close();
      return true;
    } on DatabaseException catch (e) {
      if (e.code == DatabaseErrorCode.notFound ||
          e.code == DatabaseErrorCode.cantOpenFile ||
          e.code == DatabaseErrorCode.notADatabaseFile) {
        return false;
      }
      rethrow;
    }
  }

  void _checkOpen() {
    if (_isClosed) {
      throw DatabaseException(
        'Database has been closed.',
        DatabaseErrorCode.notOpen,
      );
    }
  }

  // === Database properties ==================================================

  @override
  String get name => _name;

  /// CBL-JS has no `path` property — always null on web.
  @override
  String? get path => null;

  @override
  DatabaseConfiguration get config => _config;

  /// The underlying JS database object. Exposed for the replicator to set
  /// `JSReplicatorConfig.database`.
  JSDatabase get jsDatabase => _jsDatabase;

  // === Scope & Collection access ============================================

  @override
  Future<AsyncScope> get defaultScope async {
    _checkOpen();
    return WebScope(Scope.defaultName, collection, collections);
  }

  @override
  Future<List<AsyncScope>> get scopes async {
    _checkOpen();
    return [await defaultScope];
  }

  @override
  Future<AsyncScope?> scope(String name) async {
    _checkOpen();
    if (name == Scope.defaultName) {
      return defaultScope;
    }
    return null;
  }

  @override
  Future<AsyncCollection> get defaultCollection async {
    _checkOpen();
    final col = await collection(Collection.defaultName);
    if (col == null) {
      throw DatabaseException(
        'Default collection not found.',
        DatabaseErrorCode.notFound,
      );
    }
    return col;
  }

  @override
  Future<AsyncCollection?> collection(
    String name, [
    String scope = Scope.defaultName,
  ]) async {
    _checkOpen();
    if (scope != Scope.defaultName) {
      return null;
    }
    try {
      // CBL-JS getCollection takes only a name — no scope parameter.
      // It throws if the collection doesn't exist.
      final jsCol = _jsDatabase.getCollection(name.toJS);
      final webScope = WebScope(scope, collection, collections);
      return WebCollection(jsCol, name, webScope, this);
    } on DatabaseException catch (e) {
      // Collection not found — expected when querying for a non-existent name.
      if (e.code == DatabaseErrorCode.notFound) {
        return null;
      }
      rethrow;
    } on Object catch (e) {
      // CBL-JS may throw a plain JS error for missing collections.
      // Convert and check; rethrow anything that isn't "not found".
      final converted = convertJSError(e);
      if (converted is DatabaseException &&
          converted.code == DatabaseErrorCode.notFound) {
        return null;
      }
      throw converted;
    }
  }

  @override
  Future<List<AsyncCollection>> collections([
    String scope = Scope.defaultName,
  ]) async {
    _checkOpen();
    if (scope != Scope.defaultName) {
      return [];
    }
    final result = <AsyncCollection>[];
    for (final name in _collectionIndexes.keys) {
      final col = await collection(name);
      if (col != null) {
        result.add(col);
      }
    }
    // Always try the default collection.
    if (!_collectionIndexes.containsKey(Collection.defaultName)) {
      final col = await collection(Collection.defaultName);
      if (col != null) {
        result.add(col);
      }
    }
    return result;
  }

  @override
  Future<AsyncCollection> createCollection(
    String name, [
    String scope = Scope.defaultName,
  ]) async {
    _checkOpen();
    final existing = await collection(name, scope);
    if (existing != null) {
      return existing;
    }
    throw UnsupportedError(
      'Creating collections at runtime is not supported on web. '
      'Pass a collections map to WebDatabase.open() or declare them '
      'in the database configuration at open time.',
    );
  }

  @override
  Future<void> deleteCollection(
    String name, [
    String scope = Scope.defaultName,
  ]) {
    _checkOpen();
    throw UnsupportedError(
      'Deleting collections is not supported on web.',
    );
  }

  // === Blob operations ======================================================

  @override
  Future<void> saveBlob(Blob blob) async {
    _checkOpen();
    // Blobs are saved inline with documents on web — no separate blob store.
  }

  @override
  Future<Blob?> getBlob(Map<String, Object?> properties) {
    _checkOpen();
    // CBL-JS stores blobs inline with documents — there is no separate
    // blob store to query. Use document accessors to read blob data.
    throw UnsupportedError(
      'Standalone blob retrieval is not supported on web. '
      'On web, blobs are stored inline with documents.',
    );
  }

  // === Batch operations =====================================================

  @override
  Future<void> inBatch(FutureOr<void> Function() fn) async {
    _checkOpen();
    // CBL-JS handles batching internally. We execute the user's function
    // directly — individual save/delete calls within it are still routed
    // through the JS collection APIs.
    await fn();
  }

  // === Maintenance ===========================================================

  @override
  Future<void> performMaintenance(MaintenanceType type) async {
    _checkOpen();
    // CBL-JS only supports 'compact' maintenance.
    if (type != MaintenanceType.compact) {
      throw UnsupportedError(
        'Only MaintenanceType.compact is supported on web. '
        'CBL-JS does not implement ${type.name} maintenance.',
      );
    }
    await _jsDatabase.performMaintenance('compact'.toJS).toDartSafe();
  }

  @override
  Future<void> changeEncryptionKey(EncryptionKey? newKey) async {
    _checkOpen();
    final password = newKey?.toString().toJS;
    await _jsDatabase.changeEncryptionKey(password).toDartSafe();
  }

  // === Query ================================================================

  @override
  Future<AsyncQuery> createQuery(String query, {bool json = false}) async {
    _checkOpen();
    if (json) {
      throw UnsupportedError(
        'JSON query representation is not supported on web.',
      );
    }
    try {
      final jsQuery = _jsDatabase.createQuery(query.toJS);
      return WebQuery(jsQuery, query);
    } on Object catch (e) {
      throw convertJSError(e);
    }
  }

  // === Lifecycle =============================================================

  @override
  Future<void> close() async {
    if (_isClosed) {
      return;
    }
    _isClosed = true;
    WebDatabaseRegistry.unregister(_name);
    _jsDatabase.close();
  }

  @override
  Future<void> delete() async {
    _checkOpen();
    _isClosed = true;
    WebDatabaseRegistry.unregister(_name);
    await _jsDatabase.closeAndDelete().toDartSafe();
  }

  @override
  bool get isClosed => _isClosed;

  // === Web-only methods =====================================================

  /// Decrypts a previously encrypted database.
  ///
  /// Decrypts a previously encrypted database.
  ///
  /// CBL-JS `decrypt()` takes no parameters — the password was provided
  /// at open time.
  /// Web-only — not available in the [AsyncDatabase] interface.
  Future<void> decrypt() async {
    _checkOpen();
    await _jsDatabase.decrypt().toDartSafe();
  }

  /// Reopens the database with an optional new [password].
  ///
  /// Reopens the database in-place with an optional new [password].
  ///
  /// The same JS database handle remains valid after reopening.
  /// Web-only — not available in the [AsyncDatabase] interface.
  Future<void> reopen([String? password]) async {
    _checkOpen();
    await _jsDatabase.reopen(password?.toJS).toDartSafe();
  }

  /// Returns the number of blobs stored in this database.
  ///
  /// Web-only — not available in the [AsyncDatabase] interface.
  Future<int> countBlobs() async {
    _checkOpen();
    final count = await _jsDatabase.countBlobs().toDartSafe();
    return count.toDartInt;
  }

  /// Enables or disables verbose CBL-JS SDK debug logging.
  ///
  /// Web-only — call before opening a database.
  static void debugMode({bool enabled = true}) =>
      JSDatabase.debugMode(enabled.toJS);

  /// Configures CBL-JS to use a custom IndexedDB implementation.
  ///
  /// Web-only — call before opening a database.
  static void useIndexedDB(JSAny indexedDB, JSAny idbKeyRange) =>
      JSDatabase.useIndexedDB(indexedDB, idbKeyRange);
}

/// Registry of open [WebDatabase] instances, keyed by name.
///
/// The replicator backend uses this to obtain the [JSDatabase] reference
/// for the database that owns the collections being replicated.
abstract final class WebDatabaseRegistry {
  static final _databases = <String, WebDatabase>{};

  /// Registers an open [WebDatabase].
  static void register(WebDatabase db) => _databases[db.name] = db;

  /// Unregisters a [WebDatabase] by name (called on close/delete).
  static void unregister(String name) => _databases.remove(name);

  /// Returns the open [WebDatabase] with the given [name], or `null`.
  static WebDatabase? byName(String name) => _databases[name];

  /// Returns any open [WebDatabase], or `null`.
  static WebDatabase? get any => _databases.values.firstOrNull;
}
