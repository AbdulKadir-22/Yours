import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/storage/image_storage_service.dart';
import '../domain/entries_repository.dart';
import '../domain/journal_entry.dart';

class EntryRepositoryImpl implements EntriesRepository {
  EntryRepositoryImpl(this._db, this._imageStorage, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final ImageStorageService _imageStorage;
  final Uuid _uuid;

  @override
  Future<List<JournalEntry>> getAllEntries() async {
    final rows = await (_db.select(_db.entries)
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
    return Future.wait(rows.map(_mapEntry));
  }

  @override
  Future<JournalEntry?> getEntryById(String id) async {
    final row = await (_db.select(_db.entries)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _mapEntry(row);
  }

  Future<JournalEntry> _mapEntry(Entry row) async {
    final charLinks = await (_db.select(_db.entryCharacters)
          ..where((t) => t.entryId.equals(row.id)))
        .get();
    final imageRows = await (_db.select(_db.images)
          ..where((t) => t.entryId.equals(row.id))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();

    return JournalEntry(
      id: row.id,
      date: row.date,
      title: row.title,
      body: row.body,
      characterIds: charLinks.map((c) => c.characterId).toList(),
      imagePaths: imageRows.map((i) => i.path).toList(),
    );
  }

  @override
  Future<void> saveEntry(JournalEntry entry) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.entries)
            ..where((t) => t.id.equals(entry.id)))
          .getSingleOrNull();

      await _db.into(_db.entries).insertOnConflictUpdate(
            EntriesCompanion.insert(
              id: entry.id,
              date: entry.date,
              title: entry.title,
              body: entry.body,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );

      // Sync character links
      await (_db.delete(_db.entryCharacters)
            ..where((t) => t.entryId.equals(entry.id)))
          .go();
      for (final charId in entry.characterIds.toSet()) {
        await _db.into(_db.entryCharacters).insert(
              EntryCharactersCompanion.insert(
                entryId: entry.id,
                characterId: charId,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      // Sync images: keep existing relative paths, insert new ones
      final existingImages = await (_db.select(_db.images)
            ..where((t) => t.entryId.equals(entry.id)))
          .get();
      final existingByPath = {for (final img in existingImages) img.path: img};
      final desiredPaths = entry.imagePaths.toSet();

      for (final old in existingImages) {
        if (!desiredPaths.contains(old.path)) {
          await (_db.delete(_db.images)..where((t) => t.id.equals(old.id))).go();
          await _imageStorage.delete(old.path);
        }
      }

      for (final path in entry.imagePaths) {
        if (!existingByPath.containsKey(path)) {
          final file = await _imageStorage.resolve(path);
          final size = await file.exists() ? await file.length() : 0;
          await _db.into(_db.images).insert(
                ImagesCompanion.insert(
                  id: _uuid.v4(),
                  entryId: Value(entry.id),
                  path: path,
                  sizeBytes: Value(size),
                  createdAt: now,
                ),
              );
        }
      }
    });
  }

  @override
  Future<void> deleteEntry(String id) async {
    final imageRows = await (_db.select(_db.images)
          ..where((t) => t.entryId.equals(id)))
        .get();

    await _db.transaction(() async {
      await (_db.delete(_db.entries)..where((t) => t.id.equals(id))).go();
    });

    for (final img in imageRows) {
      await _imageStorage.delete(img.path);
    }
  }
}

