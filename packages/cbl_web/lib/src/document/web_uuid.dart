import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

final _secureRandom = Random.secure();

/// Generates a UUID in the same format as the native implementation.
String createUuid() {
  // Ported from:
  // https://github.com/couchbase/couchbase-lite-ios/blob/c93864c93ab0e2c98e73866502b2f4a6f4c97bfb/Objective-C/Internal/CBLMisc.m#L23
  final bytes = ByteData(17);
  for (var offset = 0; offset < 16; offset += 4) {
    // Use 0xFFFFFFFF instead of 1 << 32 to avoid overflow issues on web
    bytes.setUint32(offset, _secureRandom.nextInt(0x100000000));
  }
  bytes.setUint8(16, _secureRandom.nextInt(256));

  var uuid = base64Encode(Uint8List.sublistView(bytes));
  uuid = uuid
      .substring(0, uuid.length - 2)
      .replaceAll('/', '_')
      .replaceAll('+', '-');

  return '-$uuid';
}
