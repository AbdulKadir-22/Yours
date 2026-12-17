import 'character.dart';

/// Repository interface for characters.
abstract interface class CharactersRepository {
  Future<List<Character>> getAllCharacters();
  Future<Character?> getCharacterById(String id);
  Future<void> saveCharacter(Character character);
  Future<void> deleteCharacter(String id);
}

