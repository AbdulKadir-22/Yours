import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/storage/image_storage_service.dart';
import '../domain/gallery_image.dart';
import '../domain/image_repository.dart';

class ImageRepositoryImpl implements ImageRepository {
  const ImageRepositoryImpl(this._db, this._storage);

  final AppDatabase _db;
  final ImageStorageService _storage;

  @override
  Future<List<GalleryImage>> getAllImages() async {
    final query = _db.select(_db.images).join([
      leftOuterJoin(_db.entries, _db.entries.id.equalsExp(_db.images.entryId)),
    ])
      ..orderBy([OrderingTerm.desc(_db.images.createdAt)]);

    final rows = await query.get();
    return rows.map((row) {
      final img = row.readTable(_db.images);
      final entry = row.readTableOrNull(_db.entries);
      return GalleryImage(
        id: img.id,
        path: img.path,
        createdAt: img.createdAt,
        sizeBytes: img.sizeBytes,
        entryId: img.entryId,
        entryTitle: entry?.title,
        entryDate: entry?.date,
      );
    }).toList();
  }

  @override
  Future<void> deleteImages(List<String> ids) async {
    if (ids.isEmpty) return;
    final rows = await (_db.select(_db.images)
          ..where((t) => t.id.isIn(ids)))
        .get();

    await (_db.delete(_db.images)..where((t) => t.id.isIn(ids))).go();

    for (final row in rows) {
      await _storage.delete(row.path);
    }
  }
}

