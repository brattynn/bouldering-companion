import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/app_database.dart';

const dbFileName = 'bouldering_companion.sqlite';

/// Bundles the SQLite DB file + images folder into a single zip the user
/// can save anywhere, and restores from such a zip. This is the app's only
/// form of "sync" — purely manual and user-initiated.
class BackupService {
  const BackupService();

  /// Returns the path the backup was written to, or null if the user
  /// cancelled the save dialog.
  Future<String?> exportBackup() async {
    final supportDir = await getApplicationSupportDirectory();
    final dbFile = File(p.join(supportDir.path, dbFileName));
    final imagesDir = await imagesDirectory();

    final files = <String, Uint8List>{};
    if (await dbFile.exists()) {
      files[dbFileName] = await dbFile.readAsBytes();
    }
    if (await imagesDir.exists()) {
      await for (final entity in imagesDir.list()) {
        if (entity is File) {
          files['images/${p.basename(entity.path)}'] = await entity
              .readAsBytes();
        }
      }
    }

    final zipBytes = await compute(encodeBackupZip, files);

    final location = await getSaveLocation(
      suggestedName:
          'bouldering_companion_backup_${DateTime.now().millisecondsSinceEpoch}.zip',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Zip', extensions: ['zip']),
      ],
    );
    if (location == null) return null;

    final outFile = File(location.path);
    await outFile.writeAsBytes(zipBytes);
    return outFile.path;
  }

  /// Returns true if a backup file was picked and restored, false if the
  /// user cancelled the file picker.
  Future<bool> importBackup() async {
    final picked = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Zip', extensions: ['zip']),
      ],
    );
    if (picked == null) return false;
    final bytes = await picked.readAsBytes();

    final decoded = await compute(decodeBackupZip, bytes);

    final supportDir = await getApplicationSupportDirectory();
    final dbFile = File(p.join(supportDir.path, dbFileName));
    final imagesDir = await imagesDirectory();

    if (await imagesDir.exists()) {
      await imagesDir.delete(recursive: true);
    }
    await imagesDir.create(recursive: true);

    for (final entry in decoded.entries) {
      if (entry.key == dbFileName) {
        await dbFile.writeAsBytes(entry.value);
      } else if (entry.key.startsWith('images/')) {
        final target = File(p.join(supportDir.path, entry.key));
        await target.writeAsBytes(entry.value);
      }
    }
    return true;
  }
}

List<int> encodeBackupZip(Map<String, Uint8List> files) {
  final archive = Archive();
  for (final entry in files.entries) {
    archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
  }
  return ZipEncoder().encode(archive);
}

Map<String, Uint8List> decodeBackupZip(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final result = <String, Uint8List>{};
  for (final file in archive) {
    if (file.isFile) {
      result[file.name] = Uint8List.fromList(file.content as List<int>);
    }
  }
  return result;
}
