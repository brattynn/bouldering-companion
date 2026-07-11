import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../db/app_database.dart';

/// Cached resolution of the images directory path, so widgets can build
/// synchronously off [dirPath] instead of re-awaiting path_provider per card.
final imagesDirPathProvider = FutureProvider<String>((ref) async {
  final dir = await imagesDirectory();
  return dir.path;
});

class ImageStorageService {
  const ImageStorageService();

  Future<String> saveImage(File sourceFile, {required String prefix}) async {
    final dir = await imagesDirectory();
    final ext = p.extension(sourceFile.path);
    final filename = '${prefix}_${DateTime.now().microsecondsSinceEpoch}$ext';
    await sourceFile.copy(p.join(dir.path, filename));
    return filename;
  }

  Future<void> deleteImage(String? filename) async {
    if (filename == null || filename.isEmpty) return;
    final dir = await imagesDirectory();
    final file = File(p.join(dir.path, filename));
    if (await file.exists()) {
      await file.delete();
    }
  }
}

final imageStorageServiceProvider = Provider<ImageStorageService>((ref) {
  return const ImageStorageService();
});

/// Resolves a stored relative image filename to a full [File], given an
/// already-resolved images directory path (from [imagesDirPathProvider]).
File resolveImageFile(String dirPath, String filename) {
  return File(p.join(dirPath, filename));
}
