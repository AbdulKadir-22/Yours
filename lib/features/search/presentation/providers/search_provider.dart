import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../domain/search_repository.dart';

final searchResultsProvider =
    FutureProvider.family<SearchResults, String>((ref, query) async {
  if (query.trim().isEmpty) return const SearchResults();
  return ref.watch(searchRepositoryProvider).search(query);
});

class RecentSearchesNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    return ref.watch(settingsRepositoryProvider).getRecentSearches();
  }

  Future<void> add(String query) async {
    await ref.read(settingsRepositoryProvider).addRecentSearch(query);
    ref.invalidateSelf();
  }

  Future<void> clear() async {
    await ref.read(settingsRepositoryProvider).clearRecentSearches();
    ref.invalidateSelf();
  }
}

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesNotifier, List<String>>(
  RecentSearchesNotifier.new,
);

