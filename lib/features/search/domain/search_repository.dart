import '../../characters/domain/character.dart';
import '../../entries/domain/journal_entry.dart';
import '../../gallery/domain/gallery_image.dart';

class SearchResults {
  const SearchResults({
    this.entries = const [],
    this.characters = const [],
    this.images = const [],
  });

  final List<JournalEntry> entries;
  final List<Character> characters;
  final List<GalleryImage> images;

  bool get isEmpty => entries.isEmpty && characters.isEmpty && images.isEmpty;
}

abstract interface class SearchRepository {
  Future<SearchResults> search(String query);
}

