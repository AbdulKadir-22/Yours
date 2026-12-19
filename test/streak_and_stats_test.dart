import 'package:yours/features/characters/data/mock_characters_repository.dart';
import 'package:yours/features/entries/data/mock_entries_repository.dart';
import 'package:yours/features/entries/domain/journal_entry.dart';
import 'package:yours/features/home/domain/get_home_stats_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GetHomeStatsUseCase.calculateStreak', () {
    final today = DateTime(2026, 12, 16, 14, 0);

    test('returns 0 when entries list is empty', () {
      expect(GetHomeStatsUseCase.calculateStreak([], now: today), 0);
    });

    test('returns 0 when there is no entry today', () {
      final entries = [
        JournalEntry(
          id: '1',
          date: DateTime(2026, 12, 15, 20, 0),
          title: 'Yesterday',
          body: 'Body',
        ),
      ];
      expect(GetHomeStatsUseCase.calculateStreak(entries, now: today), 0);
    });

    test('counts consecutive days ending today and ignores gaps', () {
      final entries = [
        JournalEntry(
          id: '1',
          date: DateTime(2026, 12, 16, 9, 0),
          title: 'Today',
          body: 'Body',
        ),
        JournalEntry(
          id: '2',
          date: DateTime(2026, 12, 16, 21, 0),
          title: 'Today again',
          body: 'Body',
        ),
        JournalEntry(
          id: '3',
          date: DateTime(2026, 12, 15, 18, 0),
          title: 'Yesterday',
          body: 'Body',
        ),
        JournalEntry(
          id: '4',
          date: DateTime(2026, 12, 14, 18, 0),
          title: 'Two days ago',
          body: 'Body',
        ),
        JournalEntry(
          id: '5',
          date: DateTime(2026, 12, 12, 18, 0),
          title: 'Before gap',
          body: 'Body',
        ),
      ];
      expect(GetHomeStatsUseCase.calculateStreak(entries, now: today), 3);
    });
  });

  group('GetHomeStatsUseCase', () {
    test('computes stats from mock repositories', () async {
      final useCase = GetHomeStatsUseCase(
        entriesRepository: MockEntriesRepository(),
        charactersRepository: MockCharactersRepository(),
      );

      final stats = await useCase();

      expect(stats.totalEntries, 12);
      expect(stats.characterCount, 9);
      expect(stats.streak, 5);
    });
  });
}

