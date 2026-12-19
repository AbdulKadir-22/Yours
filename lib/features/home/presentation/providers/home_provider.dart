import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../../entries/domain/journal_entry.dart';
import '../../../entries/presentation/providers/entries_provider.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/domain/utils/task_date_utils.dart';
import '../../../tasks/presentation/providers/task_providers.dart';
import '../../domain/get_home_stats_use_case.dart';
import '../../domain/home_stats.dart';

final getHomeStatsUseCaseProvider = Provider<GetHomeStatsUseCase>((ref) {
  return GetHomeStatsUseCase(
    entriesRepository: ref.watch(entriesRepositoryProvider),
    charactersRepository: ref.watch(charactersRepositoryProvider),
  );
});

final homeStatsProvider = FutureProvider<HomeStats>((ref) async {
  ref.watch(entriesProvider);
  ref.watch(charactersProvider);
  return ref.read(getHomeStatsUseCaseProvider).call();
});

/// Reactive stream of tasks due today (independent of the To-do tab's selected date).
final homeTodayTasksRawProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  final today = TaskDateUtils.dateOnly(DateTime.now());
  return repo.watchTasksForDate(today);
});

/// Sorts today's/overdue tasks: overdue first, then priority descending, then time ascending.
List<Task> sortTodayTasks(List<Task> tasks, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final todayStart = TaskDateUtils.dateOnly(reference);

  bool isOverdue(Task t) {
    final d = t.deadline;
    if (d == null) return false;
    return TaskDateUtils.dateOnly(d).isBefore(todayStart);
  }

  int compareTime(Task a, Task b) {
    if (a.deadlineHasTime != b.deadlineHasTime) {
      return a.deadlineHasTime ? -1 : 1;
    }
    if (a.deadline == null && b.deadline == null) return 0;
    if (a.deadline == null) return 1;
    if (b.deadline == null) return -1;
    return a.deadline!.compareTo(b.deadline!);
  }

  final sorted = List<Task>.from(tasks);
  sorted.sort((a, b) {
    final aOverdue = isOverdue(a);
    final bOverdue = isOverdue(b);
    if (aOverdue != bOverdue) return aOverdue ? -1 : 1;

    final priorityCmp = b.priority.value.compareTo(a.priority.value);
    if (priorityCmp != 0) return priorityCmp;

    return compareTime(a, b);
  });
  return sorted;
}

@immutable
class HomeViewModel {
  const HomeViewModel({
    required this.stats,
    required this.todayTasks,
    required this.recentEntries,
  });

  final HomeStats stats;
  final List<Task> todayTasks;
  final List<JournalEntry> recentEntries;
}

final homeViewModelProvider = Provider<AsyncValue<HomeViewModel>>((ref) {
  final statsAsync = ref.watch(homeStatsProvider);
  final todayAsync = ref.watch(homeTodayTasksRawProvider);
  final overdueAsync = ref.watch(overdueTasksProvider);
  final entriesAsync = ref.watch(entriesProvider);

  if (statsAsync.hasError) {
    return AsyncValue.error(statsAsync.error!, statsAsync.stackTrace!);
  }
  if (entriesAsync.hasError) {
    return AsyncValue.error(entriesAsync.error!, entriesAsync.stackTrace!);
  }

  final stats = statsAsync.valueOrNull;
  final entries = entriesAsync.valueOrNull;
  if (stats == null || entries == null) {
    return const AsyncValue.loading();
  }

  final todayTasks = todayAsync.valueOrNull ?? const <Task>[];
  final overdueTasks = overdueAsync.valueOrNull ?? const <Task>[];

  final incompleteToday = todayTasks.where((t) => !t.isCompleted).length;
  final incompleteOverdue = overdueTasks.where((t) => !t.isCompleted).length;

  final combined = <String, Task>{};
  for (final t in overdueTasks) {
    if (!t.isCompleted) combined[t.id] = t;
  }
  for (final t in todayTasks) {
    if (!t.isCompleted) combined[t.id] = t;
  }

  final topTasks = sortTodayTasks(combined.values.toList()).take(3).toList();
  final recentEntries = entries.take(2).toList();

  return AsyncValue.data(
    HomeViewModel(
      stats: HomeStats(
        totalEntries: stats.totalEntries,
        streak: stats.streak,
        characterCount: stats.characterCount,
        tasksToday: incompleteToday,
        overdueCount: incompleteOverdue,
      ),
      todayTasks: topTasks,
      recentEntries: recentEntries,
    ),
  );
});
