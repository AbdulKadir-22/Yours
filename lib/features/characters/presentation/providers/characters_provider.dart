import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../domain/character.dart';

class CharactersNotifier extends AsyncNotifier<List<Character>> {
  @override
  Future<List<Character>> build() async {
    return ref.watch(charactersRepositoryProvider).getAllCharacters();
  }

  Future<void> saveCharacter(Character character) async {
    await ref.read(charactersRepositoryProvider).saveCharacter(character);
    ref.invalidateSelf();
    await future;
  }

  Future<void> deleteCharacter(String id) async {
    await ref.read(charactersRepositoryProvider).deleteCharacter(id);
    ref.invalidateSelf();
    await future;
  }
}

final charactersProvider =
    AsyncNotifierProvider<CharactersNotifier, List<Character>>(
  CharactersNotifier.new,
);

final characterByIdProvider =
    FutureProvider.family<Character?, String>((ref, id) async {
  final characters = await ref.watch(charactersProvider.future);
  for (final c in characters) {
    if (c.id == id) return c;
  }
  return null;
});

