import 'dart:js_interop';

/// CBL-JS SDK API version constant.
@JS('APIVersion')
external JSNumber get jsAPIVersion;

/// CBL-JS SDK version string.
@JS('Version')
external JSString get jsVersion;

/// Built-in last-write-wins conflict resolver.
///
/// Always replaces the existing document with the incoming one.
@JS('LastWriteWins')
external JSFunction get jsLastWriteWins;

/// Built-in most-writes-wins conflict resolver.
///
/// Keeps the document revision with the most edits.
@JS('MostWritesWins')
external JSFunction get jsMostWritesWins;

/// Default collection name constant.
@JS('DefaultCollectionName')
external JSString get jsDefaultCollectionName;

/// Log category for CBL-JS SDK logging.
@JS('LogCategory')
external JSString get jsLogCategory;

/// Value index type constant.
@JS('ValueIndex')
external JSString get jsValueIndex;

/// Array index type constant.
@JS('ArrayIndex')
external JSString get jsArrayIndex;
