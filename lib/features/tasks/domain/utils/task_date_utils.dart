import '../entities/task.dart';

/// Centralized date, week-start, overdue, and repeat-occurrence calculations.
abstract final class TaskDateUtils {
  /// Returns midnight (00:00:00) in local time for [date].
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Returns end of day (23:59:59.999) in local time for [date].
  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns the start of the week containing [date], based on [weekStartWeekday]
  /// (1 = Monday, 7 = Sunday, 6 = Saturday).
  static DateTime startOfWeek(DateTime date, int weekStartWeekday) {
    final normalized = dateOnly(date);
    final diff = (normalized.weekday - weekStartWeekday + 7) % 7;
    return DateTime(
      normalized.year,
      normalized.month,
      normalized.day - diff,
    );
  }

  /// Returns true if [task] is overdue as of [now].
  /// Date-only deadlines become overdue after the end of that day.
  static bool isOverdue(Task task, DateTime now) {
    if (task.isCompleted || task.deadline == null) return false;
    final deadline = task.deadline!;
    if (task.deadlineHasTime) {
      return deadline.isBefore(now);
    }
    return endOfDay(deadline).isBefore(now);
  }

  /// Computes the next occurrence deadline for a repeating [task] completed at [completedAt].
  /// Returns null if [task.repeatRule.isRepeating] is false.
  static DateTime? nextOccurrence(Task task, DateTime completedAt) {
    final rule = task.repeatRule;
    if (!rule.isRepeating) return null;

    final base = task.deadline ?? completedAt;
    final interval = rule.interval < 1 ? 1 : rule.interval;

    switch (rule.type) {
      case RepeatType.none:
        return null;
      case RepeatType.daily:
        return DateTime(
          base.year,
          base.month,
          base.day + interval,
          base.hour,
          base.minute,
        );
      case RepeatType.weekly:
        final weekdays = rule.weekdays.isEmpty ? {base.weekday} : rule.weekdays;
        // Search forward day by day up to 7 * interval + 7 days
        for (var offset = 1; offset <= 7 * interval + 7; offset++) {
          final candidate = DateTime(
            base.year,
            base.month,
            base.day + offset,
            base.hour,
            base.minute,
          );
          if (weekdays.contains(candidate.weekday)) {
            if (interval == 1 || offset > 7 * (interval - 1)) {
              return candidate;
            }
          }
        }
        return DateTime(
          base.year,
          base.month,
          base.day + 7 * interval,
          base.hour,
          base.minute,
        );
      case RepeatType.custom:
        // Custom repeats every [interval] days
        return DateTime(
          base.year,
          base.month,
          base.day + interval,
          base.hour,
          base.minute,
        );
    }
  }
}

