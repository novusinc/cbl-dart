/// Helper functions for working with queries on web platform.
///
/// Since @couchbase/lite-js returns plain JavaScript arrays/objects,
/// we convert them to formats compatible with the cbl package.
library;

import 'dart:js_interop';

import 'package:cbl/cbl.dart';

import '../support/js_interop_utils.dart';

/// Converts JS query results to a list of result maps.
///
/// This provides the raw data that can be wrapped in Result objects.
List<Map<String, Object?>> convertJSQueryResults(JSArray<JSAny> jsResults) {
  final results = <Map<String, Object?>>[];
  
  for (final jsResult in jsResults.toDartList) {
    if (jsResult is JSObject) {
      final map = jsObjectToDartMap(jsResult);
      results.add(map);
    }
  }
  
  return results;
}

/// Converts query parameters to JS format.
Map<String, Object?> parametersToMap(dynamic parameters) {
  if (parameters == null) {
    return {};
  }
  
  // Parameters implements DictionaryInterface
  if (parameters is DictionaryInterface) {
    return parameters.toPlainMap();
  }
  
  return {};
}

/// SECURITY: Validates a query string before execution.
///
/// Prevents SQL injection and validates query structure.
void validateQueryString(String query) {
  if (query.trim().isEmpty) {
    throw ArgumentError('Query string cannot be empty');
  }
  
  // SECURITY: Check for reasonable length
  if (query.length > 100000) {
    throw ArgumentError('Query exceeds maximum length of 100KB');
  }
  
  // SECURITY: Basic SQL injection prevention
  // Note: The cbl package and @couchbase/lite-js handle parameterized queries
  // which is the proper way to prevent injection
  final queryLower = query.toLowerCase();
  
  // Check for dangerous patterns (this is basic - parameterized queries are the real solution)
  final dangerousPatterns = [
    '--',  // SQL comments
    '/*',  // Multi-line comments
    'xp_',  // Extended stored procedures
    'sp_',  // System stored procedures
  ];
  
  for (final pattern in dangerousPatterns) {
    if (queryLower.contains(pattern)) {
      throw ArgumentError(
        'Query contains potentially unsafe pattern: $pattern. '
        'Use parameterized queries instead.',
      );
    }
  }
}
