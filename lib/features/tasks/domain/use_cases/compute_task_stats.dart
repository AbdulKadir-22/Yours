import '../entities/task.dart';
import '../utils/task_date_utils.dart';

class ComputeTaskStats {
  const ComputeTaskStats();

  TaskStats call(
    List<Task> tasks, {
    DateTime? now,
    int weekStartWeekday = DateTime.monday,
  }) {
    final ref = now ?? DateTime.now();
    final today = TaskDateUtils.dateOnly(ref);
    final weekStart = TaskDateUtils.startOfWeek(today, weekStartWeekday);

    var dueToday = 0;
    var overdueCount = 0;
    var completedThisWeek = 0;
    final completedDays = <DateTime>{};

    for (final task in tasks) {
      if (task.completedAt != null) {
        final completedDay = TaskDateUtils.dateOnly(task.completedAt!);
        completedDays.add(completedDay);
        if (!completedDay.isBefore(weekStart) && !completedDay.isAfter(today)) {
          completedThisWeek++;
        }
      }

      if (!task.isCompleted) {
        if (TaskDateUtils.isOverdue(task, ref)) {
          overdueCount++;
        }
        if (task.deadline != null &&
            TaskDateUtils.isSameDay(task.deadline!, today)) {
          dueToday++;
        }
      }
    }

    var streak = 0;
    var cursor = completedDays.contains(today)
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    while (completedDays.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    return TaskStats(
      dueToday: dueToday,
      overdueCount: overdueCount,
      completedThisWeek: completedThisWeek,
      completionStreak: streak,
    );
  }
}

