import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Result of saving an image to local storage.
class StoredImage {
  const StoredImage({
    required this.relativePath,
    required this.thumbnailRelativePath,
    required this.sizeBytes,
  });

  final String relativePath;
  final String thumbnailRelativePath;
  final int sizeBytes;
}

/// Interface for storing, resolving, and deleting local journal images.
abstract interface class ImageStorageService {
  Future<StoredImage> save(String sourcePath);

  /// Compresses an avatar image to WebP (max 512px, quality 80) and saves it
  /// under `<appDocuments>/avatars/`. Returns the absolute path on disk.
  Future<String> saveAvatar(String sourcePath);

  Future<void> delete(String relativePath);
  Future<File> resolve(String relativePath);
  Future<File> resolveThumbnail(String relativePath);
  String thumbnailPathFor(String relativePath);
}

/// Converts picked images to WebP (quality 80, max side 1600px) and generates
/// 300px WebP thumbnails in `<appDocuments>/images/thumbs/`.
class LocalImageStorageService implements ImageStorageService {
  LocalImageStorageService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  Future<Directory> get _docsDir async => getApplicationDocumentsDirectory();

  @override
  String thumbnailPathFor(String relativePath) {
    final fileName = p.basename(relativePath);
    return p.join('images', 'thumbs', fileName);
  }

  @override
  Future<StoredImage> save(String sourcePath) async {
    final docs = await _docsDir;
    final imagesDir = Directory(p.join(docs.path, 'images'));
    final thumbsDir = Directory(p.join(docs.path, 'images', 'thumbs'));
    if (!await imagesDir.exists()) await imagesDir.create(recursive: true);
    if (!await thumbsDir.exists()) await thumbsDir.create(recursive: true);

    final id = _uuid.v4();
    final relPath = p.join('images', '$id.webp');
    final thumbRelPath = p.join('images', 'thumbs', '$id.webp');

    final targetPath = p.join(docs.path, relPath);
    final thumbTargetPath = p.join(docs.path, thumbRelPath);

    final compressed = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      format: CompressFormat.webp,
      quality: 80,
      minWidth: 1600,
      minHeight: 1600,
    );

    if (compressed == null) {
      // Fallback: copy original if compression is unsupported on current platform.
      await File(sourcePath).copy(targetPath);
    }

    final thumbCompressed = await FlutterImageCompress.compressAndGetFile(
      targetPath,
      thumbTargetPath,
      format: CompressFormat.webp,
      quality: 75,
      minWidth: 300,
      minHeight: 300,
    );

    if (thumbCompressed == null) {
      await File(targetPath).copy(thumbTargetPath);
    }

    final sizeBytes = await File(targetPath).length();
    return StoredImage(
      relativePath: relPath,
      thumbnailRelativePath: thumbRelPath,
      sizeBytes: sizeBytes,
    );
  }

  @override
  Future<String> saveAvatar(String sourcePath) async {
    final docs = await _docsDir;
    final avatarsDir = Directory(p.join(docs.path, 'avatars'));
    if (!await avatarsDir.exists()) await avatarsDir.create(recursive: true);

    final id = _uuid.v4();
    final targetPath = p.join(avatarsDir.path, '$id.webp');

    final compressed = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      format: CompressFormat.webp,
      quality: 80,
      minWidth: 512,
      minHeight: 512,
    );

    if (compressed == null) {
      // Fallback: copy original if compression is unsupported on current platform.
      await File(sourcePath).copy(targetPath);
    }

    return targetPath;
  }

  @override
  Future<void> delete(String relativePath) async {
    final file = await resolve(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
    final thumb = await resolveThumbnail(relativePath);
    if (await thumb.exists()) {
      await thumb.delete();
    }
  }

  @override
  Future<File> resolve(String relativePath) async {
    final docs = await _docsDir;
    return File(p.join(docs.path, relativePath));
  }

  @override
  Future<File> resolveThumbnail(String relativePath) async {
    final docs = await _docsDir;
    return File(p.join(docs.path, thumbnailPathFor(relativePath)));
  }
}

