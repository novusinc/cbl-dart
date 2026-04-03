/// Storage quota management for IndexedDB on web platform
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import '../support/web_errors.dart';

/// Storage quota information
final class StorageQuota {
  StorageQuota({
    required this.usage,
    required this.quota,
  });

  /// Current storage usage in bytes
  final int usage;

  /// Total storage quota in bytes
  final int quota;

  /// Available storage in bytes
  int get available => quota - usage;

  /// Usage as a percentage (0.0 to 1.0)
  double get usagePercent => quota > 0 ? usage / quota : 0.0;

  /// Whether storage is nearly full (>90%)
  bool get isNearlyFull => usagePercent > 0.9;

  /// Whether storage is critically full (>95%)
  bool get isCriticallyFull => usagePercent > 0.95;

  @override
  String toString() =>
      'StorageQuota(usage: ${(usage / (1024 * 1024)).toStringAsFixed(2)} MB, '
      'quota: ${(quota / (1024 * 1024)).toStringAsFixed(2)} MB, '
      '${(usagePercent * 100).toStringAsFixed(1)}% used)';
}

/// Storage quota manager for web databases.
final class StorageQuotaManager {
  /// Optional callback invoked when storage is nearly full but not yet
  /// critical. Set this to route warnings through your logging system
  /// instead of dropping them silently.
  static void Function(String message)? onWarning;

  /// Gets the current storage quota information.
  static Future<StorageQuota> estimate() async {
    try {
      // Use StorageManager API if available
      final navigator = _getNavigator();
      if (navigator == null) {
        return StorageQuota(usage: 0, quota: 0);
      }

      final storage = navigator.storage;
      if (storage == null) {
        return StorageQuota(usage: 0, quota: 0);
      }

      final estimate = await storage.estimate().toDartSafe();
      final usageRaw = estimate.getProperty<JSAny?>('usage'.toJS);
      final usage = usageRaw != null && usageRaw.typeofEquals('number')
          ? (usageRaw as JSNumber).toDartInt
          : 0;
      final quotaRaw = estimate.getProperty<JSAny?>('quota'.toJS);
      final quota = quotaRaw != null && quotaRaw.typeofEquals('number')
          ? (quotaRaw as JSNumber).toDartInt
          : 0;

      return StorageQuota(usage: usage, quota: quota);
    } on Object catch (_) {
      // If API not available, return zero quota.
      return StorageQuota(usage: 0, quota: 0);
    }
  }

  /// Requests persistent storage (prevents automatic eviction)
  static Future<bool> requestPersistentStorage() async {
    try {
      final navigator = _getNavigator();
      if (navigator == null) return false;

      final storage = navigator.storage;
      if (storage == null) return false;

      final result = await storage.persist().toDartSafe();
      return result.toDart;
    } on Object catch (_) {
      return false;
    }
  }

  /// Checks if storage is persistent.
  static Future<bool> isPersisted() async {
    try {
      final navigator = _getNavigator();
      if (navigator == null) return false;

      final storage = navigator.storage;
      if (storage == null) return false;

      final result = await storage.persisted().toDartSafe();
      return result.toDart;
    } on Object catch (_) {
      return false;
    }
  }

  /// Monitors storage and throws if quota exceeded
  static Future<void> checkQuota() async {
    final quota = await estimate();
    
    if (quota.isCriticallyFull) {
      throw StorageQuotaException(
        'Storage critically full: ${(quota.usagePercent * 100).toStringAsFixed(1)}% used. '
        'Please free up space or compact the database.',
        quota: quota,
      );
    }
    
    if (quota.isNearlyFull && onWarning != null) {
      onWarning!(
        'Storage nearly full: '
        '${(quota.usagePercent * 100).toStringAsFixed(1)}% used',
      );
    }
  }

  static JSNavigator? _getNavigator() {
    try {
      return navigator;
    } on Object catch (_) {
      return null;
    }
  }
}

/// JS Navigator binding
@JS('navigator')
external JSNavigator get navigator;

@JS()
extension type JSNavigator._(JSObject _) implements JSObject {
  external JSStorageManager? get storage;
}

@JS()
extension type JSStorageManager._(JSObject _) implements JSObject {
  external JSPromise<JSObject> estimate();
  external JSPromise<JSBoolean> persist();
  external JSPromise<JSBoolean> persisted();
}

/// Exception thrown when storage quota is exceeded
final class StorageQuotaException implements Exception {
  StorageQuotaException(this.message, {required this.quota});

  final String message;
  final StorageQuota quota;

  @override
  String toString() => 'StorageQuotaException: $message\n$quota';
}
