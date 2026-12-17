import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' as db;
import '../domain/character.dart';
import '../domain/characters_repository.dart';

class CharacterRepositoryImpl implements CharactersRepository {
  const CharacterRepositoryImpl(this._db);

  final db.AppDatabase _db;

  @override
  Future<List<Character>> getAllCharacters() async {
    final rows = await (_db.select(_db.characters)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return Future.wait(rows.map(_mapCharacter));
  }

  @override
  Future<Character?> getCharacterById(String id) async {
    final row = await (_db.select(_db.characters)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _mapCharacter(row);
  }

  Future<Character> _mapCharacter(db.Character row) async {
    final links = await (_db.select(_db.entryCharacters)
          ..where((t) => t.characterId.equals(row.id)))
        .get();
    return Character(
      id: row.id,
      name: row.name,
      relation: row.relation,
      photoPath: row.photoPath,
      birthday: row.birthday,
      metOn: row.metOn,
      notes: row.notes,
      entryIds: links.map((l) => l.entryId).toList(),
    );
  }

  @override
  Future<void> saveCharacter(Character character) async {
    final existing = await (_db.select(_db.characters)
          ..where((t) => t.id.equals(character.id)))
        .getSingleOrNull();

    await _db.into(_db.characters).insertOnConflictUpdate(
          db.CharactersCompanion.insert(
            id: character.id,
            name: character.name,
            relation: character.relation,
            photoPath: Value(character.photoPath),
            birthday: Value(character.birthday),
            metOn: Value(character.metOn),
            notes: Value(character.notes),
            createdAt: existing?.createdAt ?? DateTime.now(),
          ),
        );
  }

  @override
  Future<void> deleteCharacter(String id) async {
    await (_db.delete(_db.characters)..where((t) => t.id.equals(id))).go();
  }
}

