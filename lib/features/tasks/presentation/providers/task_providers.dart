import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../data/reminder_scheduler_impl.dart';
import '../../data/task_repository_impl.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/reminder_scheduler.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/use_cases/complete_task.dart';
import '../../domain/use_cases/compute_task_stats.dart';
import '../../domain/use_cases/create_task.dart';
import '../../domain/use_cases/delete_task.dart';
import '../../domain/use_cases/reschedule_task.dart';
import '../../domain/use_cases/update_task.dart';
import '../../domain/utils/task_date_utils.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return TaskRepositoryImpl(db);
});

final showTaskTitlesInNotificationsProvider = StateProvider<bool>((ref) => false);

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  return ReminderSchedulerImpl(
    showTaskTitlesInNotifications: () async {
      return ref.read(showTaskTitlesInNotificationsProvider);
    },
  );
});

final createTaskUseCaseProvider = Provider<CreateTask>((ref) {
  return CreateTask(
    ref.watch(taskRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  );
});

final updateTaskUseCaseProvider = Provider<UpdateTask>((ref) {
  return UpdateTask(
    ref.watch(taskRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  );
});

final completeTaskUseCaseProvider = Provider<CompleteTask>((ref) {
  return CompleteTask(
    ref.watch(taskRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  );
});

final rescheduleTaskUseCaseProvider = Provider<RescheduleTask>((ref) {
  return RescheduleTask(
    ref.watch(taskRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  );
});

final deleteTaskUseCaseProvider = Provider<DeleteTask>((ref) {
  return DeleteTask(
    ref.watch(taskRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  );
});

/// Selected date on the To-do week strip (null = Anytime).
final selectedDateProvider = StateProvider<DateTime?>((ref) {
  return TaskDateUtils.dateOnly(DateTime.now());
});

/// User's week-start setting (1 = Monday, 7 = Sunday, 6 = Saturday).
final weekStartWeekdayProvider = StateProvider<int>((ref) => DateTime.monday);

/// Start of the currently visible week on the WeekStrip.
final weekStartProvider = StateProvider<DateTime>((ref) {
  final selected = ref.watch(selectedDateProvider) ?? DateTime.now();
  final weekday = ref.watch(weekStartWeekdayProvider);
  return TaskDateUtils.startOfWeek(selected, weekday);
});

final weekSummariesProvider = StreamProvider<List<TaskDaySummary>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  final start = ref.watch(weekStartProvider);
  final end = DateTime(start.year, start.month, start.day + 6);
  return repo.watchDaySummaries(start, end);
});

final taskFilterProvider = StateProvider<TaskFilter>((ref) => TaskFilter.all);

final tasksForSelectedDateProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  final selected = ref.watch(selectedDateProvider);
  if (selected == null) {
    return repo.watchAnytimeTasks();
  }
  return repo.watchTasksForDate(selected);
});

final overdueTasksProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  return repo.watchOverdue(DateTime.now());
});

final taskDetailProvider = StreamProvider.family<Task?, String>((ref, id) {
  final repo = ref.watch(taskRepositoryProvider);
  return repo.watchById(id);
});

final reminderPermissionProvider =
    FutureProvider<ReminderPermissionStatus>((ref) {
  return ref.watch(reminderSchedulerProvider).getPermissionStatus();
});

final taskStatsProvider = StreamProvider<TaskStats>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  final weekStart = ref.watch(weekStartWeekdayProvider);
  const compute = ComputeTaskStats();
  // Watch today's tasks + overdue as a reactive trigger, then compute full stats
  return repo.watchDaySummaries(
    DateTime(2000, 1, 1),
    DateTime(2100, 1, 1),
  ).asyncMap((_) async {
    final all = await repo.getAllTasks();
    return compute(all, weekStartWeekday: weekStart);
  });
});

