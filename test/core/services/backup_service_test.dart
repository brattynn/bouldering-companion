import 'dart:convert';
import 'dart:typed_data';

import 'package:bouldering_companion/core/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encodeBackupZip / decodeBackupZip round-trips files byte-for-byte', () {
    final dbBytes = Uint8List.fromList(utf8.encode('fake sqlite bytes'));
    final imageBytes = Uint8List.fromList(List.generate(256, (i) => i % 256));

    final files = {
      dbFileName: dbBytes,
      'images/route_1.jpg': imageBytes,
    };

    final zipBytes = encodeBackupZip(files);
    final decoded = decodeBackupZip(Uint8List.fromList(zipBytes));

    expect(decoded.keys, containsAll(files.keys));
    expect(decoded[dbFileName], equals(dbBytes));
    expect(decoded['images/route_1.jpg'], equals(imageBytes));
  });

  test('decodeBackupZip of an empty archive returns an empty map', () {
    final zipBytes = encodeBackupZip({});
    final decoded = decodeBackupZip(Uint8List.fromList(zipBytes));
    expect(decoded, isEmpty);
  });
}
