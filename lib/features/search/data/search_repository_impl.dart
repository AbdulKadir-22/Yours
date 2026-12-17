import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' as db;
import '../../characters/domain/character.dart';
import '../../entries/domain/journal_entry.dart';
import '../../gallery/domain/gallery_image.dart';
import '../domain/search_repository.dart';

/// Sanitizes user input for FTS5 prefix queries (`term*`).
/// Strips FTS5 special characters so malformed queries cannot crash SQLite.
String sanitizeFtsQuery(String raw) {
  final cleaned = raw
      .replaceAll(RegExp(r'["*\-^():{}\[\]]'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return '';
  final tokens = cleaned
      .split(' ')
      .where((t) => t.isNotEmpty)
      .map((t) => '$t*')
      .toList();
  return tokens.join(' ');
}

class SearchRepositoryImpl implements SearchRepository {
  const SearchRepositoryImpl(this._db);

  final db.AppDatabase _db;

  @override
  Future<SearchResults> search(String query) async {
    final ftsQuery = sanitizeFtsQuery(query);
    if (ftsQuery.isEmpty) return const SearchResults();

    final entryRows = await _db.customSelect(
      '''
      SELECT e.* FROM entries e
      INNER JOIN entries_fts f ON e.rowid = f.rowid
      WHERE entries_fts MATCH ?
      ORDER BY e.date DESC
      ''',
      variables: [Variable.withString(ftsQuery)],
      readsFrom: {_db.entries},
    ).get();

    final entries = entryRows.map((row) {
      return JournalEntry(
        id: row.read<String>('id'),
        date: row.read<DateTime>('date'),
        title: row.read<String>('title'),
        body: row.read<String>('body'),
      );
    }).toList();

    final charRows = await _db.customSelect(
      '''
      SELECT c.* FROM characters c
      INNER JOIN characters_fts f ON c.rowid = f.rowid
      WHERE characters_fts MATCH ?
      ORDER BY c.name ASC
      ''',
      variables: [Variable.withString(ftsQuery)],
      readsFrom: {_db.characters},
    ).get();

    final characters = <Character>[];
    for (final row in charRows) {
      final id = row.read<String>('id');
      final links = await (_db.select(_db.entryCharacters)
            ..where((t) => t.characterId.equals(id)))
          .get();
      characters.add(Character(
        id: id,
        name: row.read<String>('name'),
        relation: row.read<String>('relation'),
        photoPath: row.readNullable<String>('photo_path'),
        birthday: row.readNullable<DateTime>('birthday'),
        metOn: row.readNullable<DateTime>('met_on'),
        notes: row.read<String>('notes'),
        entryIds: links.map((l) => l.entryId).toList(),
      ));
    }

    final matchedEntryIds = entries.map((e) => e.id).toList();
    final images = <GalleryImage>[];
    if (matchedEntryIds.isNotEmpty) {
      final imgRows = await (_db.select(_db.images)
            ..where((t) => t.entryId.isIn(matchedEntryIds)))
          .get();
      final entryMap = {for (final e in entries) e.id: e};
      for (final img in imgRows) {
        final parent = img.entryId != null ? entryMap[img.entryId] : null;
        images.add(GalleryImage(
          id: img.id,
          path: img.path,
          createdAt: img.createdAt,
          sizeBytes: img.sizeBytes,
          entryId: img.entryId,
          entryTitle: parent?.title,
          entryDate: parent?.date,
        ));
      }
    }

    return SearchResults(
      entries: entries,
      characters: characters,
      images: images,
    );
  }
}

