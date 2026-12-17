import '../../../core/utils/extensions.dart';
import '../../characters/domain/characters_repository.dart';
import '../../entries/domain/entries_repository.dart';
import '../../entries/domain/journal_entry.dart';
import 'home_stats.dart';

/// Computes [HomeStats] from the entries and characters repositories.
class GetHomeStatsUseCase {
  const GetHomeStatsUseCase({
    required EntriesRepository entriesRepository,
    required CharactersRepository charactersRepository,
  })  : _entriesRepository = entriesRepository,
        _charactersRepository = charactersRepository;

  final EntriesRepository _entriesRepository;
  final CharactersRepository _charactersRepository;

  Future<HomeStats> call({DateTime? now}) async {
    final entries = await _entriesRepository.getAllEntries();
    final characters = await _charactersRepository.getAllCharacters();
    return HomeStats(
      totalEntries: entries.length,
      streak: calculateStreak(entries, now: now),
      characterCount: characters.length,
    );
  }

  /// Calculates consecutive days ending today with at least one entry.
  static int calculateStreak(List<JournalEntry> entries, {DateTime? now}) {
    if (entries.isEmpty) return 0;

    final entryDays = entries.map((e) => e.date.dateOnly).toSet();
    var cursor = (now ?? DateTime.now()).dateOnly;
    var streak = 0;

    while (entryDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return streak;
  }
}

