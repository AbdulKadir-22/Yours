import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';

/// Deletes image files in `<appDocuments>/images/` that have no matching row in DB.
class CleanupOrphanImagesUseCase {
  const CleanupOrphanImagesUseCase(this._db);

  final AppDatabase _db;

  Future<int> call() async {
    final docs = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(docs.path, 'images'));
    if (!await imagesDir.exists()) return 0;

    final dbImages = await _db.select(_db.images).get();
    final dbCharacters = await _db.select(_db.characters).get();

    final referenced = <String>{
      for (final img in dbImages) img.path,
      for (final c in dbCharacters)
        if (c.photoPath != null && c.photoPath!.isNotEmpty) c.photoPath!,
    };

    var deletedCount = 0;
    await for (final entity in imagesDir.list(recursive: true)) {
      if (entity is! File) continue;
      final rel = p.relative(entity.path, from: docs.path);
      final fileName = p.basename(rel);
      final isThumb = rel.contains('thumbs');
      final mainRel = isThumb ? p.join('images', fileName) : rel;

      if (!referenced.contains(mainRel)) {
        await entity.delete();
        deletedCount++;
      }
    }
    return deletedCount;
  }
}

