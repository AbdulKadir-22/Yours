import '../domain/character.dart';
import '../domain/characters_repository.dart';

/// In-memory mock implementation of [CharactersRepository] seeded with 9 characters.
class MockCharactersRepository implements CharactersRepository {
  final List<Character> _characters = [
    Character(
      id: 'c1',
      name: 'Aiko',
      relation: 'Friend',
      birthday: DateTime(1996, 4, 12),
      metOn: DateTime(2019, 9, 3),
      notes: 'Met at the design studio. Loves film photography and matcha.',
      entryIds: const ['e1', 'e9'],
    ),
    Character(
      id: 'c2',
      name: 'Dad',
      relation: 'Family',
      birthday: DateTime(1965, 11, 2),
      notes: 'Always up for early morning walks and chess.',
      entryIds: const ['e1', 'e6'],
    ),
    Character(
      id: 'c3',
      name: 'Aiden',
      relation: 'Brother',
      birthday: DateTime(1999, 7, 21),
      notes: 'Younger brother. Lives across town.',
      entryIds: const ['e2', 'e6'],
    ),
    Character(
      id: 'c4',
      name: 'Maya',
      relation: 'Colleague',
      metOn: DateTime(2022, 2, 14),
      notes: 'Lead product designer on the core team.',
      entryIds: const ['e7'],
    ),
    Character(
      id: 'c5',
      name: 'Kenji',
      relation: 'Mentor',
      metOn: DateTime(2020, 5, 10),
      notes: 'Former staff engineer. Great for architectural sanity checks.',
      entryIds: const ['e4'],
    ),
    Character(
      id: 'c6',
      name: 'Mom',
      relation: 'Family',
      birthday: DateTime(1967, 3, 18),
      notes: 'Best cook in the family.',
      entryIds: const ['e6'],
    ),
    Character(
      id: 'c7',
      name: 'Liam',
      relation: 'Friend',
      metOn: DateTime(2017, 10, 1),
      notes: 'College roommate, recently moved to Lisbon.',
      entryIds: const ['e11'],
    ),
    Character(
      id: 'c8',
      name: 'Elena',
      relation: 'Friend',
      metOn: DateTime(2021, 6, 8),
      notes: 'Pottery class partner.',
    ),
    Character(
      id: 'c9',
      name: 'Noah',
      relation: 'Colleague',
      metOn: DateTime(2023, 1, 9),
      notes: 'Backend engineer who loves pour-over coffee.',
    ),
  ];

  @override
  Future<List<Character>> getAllCharacters() async {
    return List<Character>.from(_characters);
  }

  @override
  Future<Character?> getCharacterById(String id) async {
    for (final c in _characters) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<void> saveCharacter(Character character) async {
    final index = _characters.indexWhere((c) => c.id == character.id);
    if (index >= 0) {
      _characters[index] = character;
    } else {
      _characters.add(character);
    }
  }

  @override
  Future<void> deleteCharacter(String id) async {
    _characters.removeWhere((c) => c.id == id);
  }
}

