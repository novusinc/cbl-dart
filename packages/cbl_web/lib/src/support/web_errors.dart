import 'dart:js_interop';

import 'package:cbl/cbl.dart';

import '../bindings/cbl_js_events.dart';

/// Converts a JS error to a [CouchbaseLiteException].
///
/// Uses type-safe [JSError] extension type for error parsing.
CouchbaseLiteException convertJSError(Object error) {
  // On web, JS errors are JSAny. Use try/catch for the cast since
  // `is` checks on JS extension types may not be reliable.
  final JSError errorObj;
  try {
    errorObj = (error as JSAny) as JSError;
  } on Object catch (_) {
    return DatabaseException(
      error.toString(),
      DatabaseErrorCode.unexpectedError,
    );
  }

  final nameStr = errorObj.name?.toDart ?? 'Error';
  final messageStr = errorObj.message?.toDart ?? 'Unknown error';
  final code = errorObj.code;

  return switch (nameStr) {
    'QuotaExceededError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.iOError,
    ),
    'EncryptionError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.crypto,
    ),
    'InvalidQueryError' || 'QueryError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.invalidQuery,
      queryString: errorObj.query?.toDart,
      errorPosition: _jsToInt(errorObj.position),
    ),
    'NetworkError' || 'ConnectionError' => NetworkException(
      messageStr,
      _mapNetworkErrorCode(code),
    ),
    'HTTPError' => HttpException(
      messageStr,
      _mapHttpErrorCode(code),
    ),
    'WebSocketError' => WebSocketException(
      messageStr,
      _mapWebSocketErrorCode(code),
    ),
    'NotFoundError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.notFound,
    ),
    'ConflictError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.conflict,
    ),
    'MultipleConflictsError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.conflict,
    ),
    'InterruptedQueryError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.unexpectedError,
    ),
    'N1QLParseError' => DatabaseException(
      messageStr,
      DatabaseErrorCode.invalidQuery,
      queryString: errorObj.query?.toDart,
      errorPosition: _jsToInt(errorObj.position),
    ),
    'ReplicatorError' => NetworkException(
      messageStr,
      _mapNetworkErrorCode(code),
    ),
    _ => DatabaseException(
      messageStr,
      _mapDatabaseErrorCode(code),
    ),
  };
}

// === Helpers for extracting values from JSAny ==============================

/// Extracts a Dart [String] from a [JSAny], regardless of whether the JS
/// value is a string or a number.
String? _jsToString(JSAny? value) {
  if (value == null || value.isUndefined) {
    return null;
  }
  if (value.typeofEquals('string')) {
    return (value as JSString).toDart;
  }
  if (value.typeofEquals('number')) {
    return (value as JSNumber).toDartInt.toString();
  }
  return null;
}

/// Extracts a Dart [int] from a [JSAny], regardless of whether the JS value
/// is a number or a numeric string.
int? _jsToInt(JSAny? value) {
  if (value == null || value.isUndefined) {
    return null;
  }
  if (value.typeofEquals('number')) {
    return (value as JSNumber).toDartInt;
  }
  if (value.typeofEquals('string')) {
    return int.tryParse((value as JSString).toDart);
  }
  return null;
}

// === Error code mapping ====================================================

DatabaseErrorCode _mapDatabaseErrorCode(JSAny? code) {
  final str = _jsToString(code);
  if (str == null) {
    return DatabaseErrorCode.unexpectedError;
  }
  return switch (str) {
    'NOT_FOUND' => DatabaseErrorCode.notFound,
    'CONFLICT' => DatabaseErrorCode.conflict,
    'INVALID_PARAMETER' => DatabaseErrorCode.invalidParameter,
    'NOT_WRITABLE' => DatabaseErrorCode.notWriteable,
    'CORRUPT_DATA' => DatabaseErrorCode.corruptData,
    'BUSY' => DatabaseErrorCode.busy,
    'NOT_OPEN' => DatabaseErrorCode.notOpen,
    'CANT_OPEN_FILE' => DatabaseErrorCode.cantOpenFile,
    'IO_ERROR' => DatabaseErrorCode.iOError,
    'MEMORY_ERROR' => DatabaseErrorCode.memoryError,
    'CRYPTO' => DatabaseErrorCode.crypto,
    'INVALID_QUERY' => DatabaseErrorCode.invalidQuery,
    'MISSING_INDEX' => DatabaseErrorCode.missingIndex,
    'INVALID_QUERY_PARAM' => DatabaseErrorCode.invalidQueryParam,
    'NOT_A_DATABASE_FILE' => DatabaseErrorCode.notADatabaseFile,
    'WRONG_FORMAT' => DatabaseErrorCode.wrongFormat,
    'BAD_DOC_ID' => DatabaseErrorCode.badDocId,
    _ => DatabaseErrorCode.unexpectedError,
  };
}

NetworkErrorCode _mapNetworkErrorCode(JSAny? code) {
  final str = _jsToString(code);
  if (str == null) {
    return NetworkErrorCode.unknown;
  }
  return switch (str) {
    'DNS_FAILURE' => NetworkErrorCode.dnsFailure,
    'UNKNOWN_HOST' => NetworkErrorCode.unknownHost,
    'TIMEOUT' => NetworkErrorCode.timeout,
    'INVALID_URL' => NetworkErrorCode.invalidURL,
    'TOO_MANY_REDIRECTS' => NetworkErrorCode.tooManyRedirects,
    'TLS_HANDSHAKE_FAILED' => NetworkErrorCode.tlsHandshakeFailed,
    'TLS_CERT_EXPIRED' => NetworkErrorCode.tlsCertExpired,
    'TLS_CERT_UNTRUSTED' => NetworkErrorCode.tlsCertUntrusted,
    'TLS_CLIENT_CERT_REQUIRED' => NetworkErrorCode.tlsClientCertRequired,
    'TLS_CLIENT_CERT_REJECTED' => NetworkErrorCode.tlsClientCertRejected,
    'TLS_CERT_UNKNOWN_ROOT' => NetworkErrorCode.tlsCertUnknownRoot,
    'TLS_CERT_REVOKED' => NetworkErrorCode.tlsCertRevoked,
    'TLS_CERT_NAME_MISMATCH' => NetworkErrorCode.tlsCertNameMismatch,
    _ => NetworkErrorCode.unknown,
  };
}

HttpErrorCode? _mapHttpErrorCode(JSAny? code) {
  final numCode = _jsToInt(code);
  if (numCode == null) {
    return null;
  }
  return switch (numCode) {
    401 => HttpErrorCode.authRequired,
    403 => HttpErrorCode.forbidden,
    404 => HttpErrorCode.notFound,
    407 => HttpErrorCode.proxyAuthRequired,
    409 => HttpErrorCode.conflict,
    413 => HttpErrorCode.entityTooLarge,
    418 => HttpErrorCode.imATeapot,
    500 => HttpErrorCode.internalServerError,
    501 => HttpErrorCode.notImplemented,
    503 => HttpErrorCode.serviceUnavailable,
    _ => null,
  };
}

WebSocketErrorCode? _mapWebSocketErrorCode(JSAny? code) {
  final numCode = _jsToInt(code);
  if (numCode == null) {
    return null;
  }
  return switch (numCode) {
    1001 => WebSocketErrorCode.goingAway,
    1002 => WebSocketErrorCode.protocolError,
    1003 => WebSocketErrorCode.dataError,
    1006 => WebSocketErrorCode.abnormalClose,
    1007 => WebSocketErrorCode.badMessageFormat,
    1008 => WebSocketErrorCode.policyError,
    1009 => WebSocketErrorCode.messageTooBig,
    1010 => WebSocketErrorCode.missingExtension,
    1011 => WebSocketErrorCode.cantFulfill,
    _ => null,
  };
}

/// Extension to safely execute JS Promise operations with error handling.
extension SafeJSPromise<T extends JSAny?> on JSPromise<T> {
  /// Converts this Promise to a Dart Future, catching JS errors and
  /// converting them to [CouchbaseLiteException] via [convertJSError].
  Future<T> toDartSafe() async {
    try {
      return await toDart;
    } on Object catch (e) {
      throw convertJSError(e);
    }
  }
}
