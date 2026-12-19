import 'package:diary/core/utils/date_formatter.dart';
import 'package:diary/features/home/domain/home_stats.dart';
import 'package:diary/features/home/presentation/providers/home_provider.dart';
import 'package:diary/features/tasks/domain/entities/task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatCompactTime', () {
    test('formats morning, afternoon, noon, midnight, and minutes', () {
      expect(formatCompactTime(DateTime(2026, 1, 1, 0, 0)), '12:00a');
      expect(formatCompactTime(DateTime(2026, 1, 1, 9, 0)), '9:00a');
      expect(formatCompactTime(DateTime(2026, 1, 1, 12, 0)), '12:00p');
      expect(formatCompactTime(DateTime(2026, 1, 1, 18, 0)), '6:00p');
      expect(formatCompactTime(DateTime(2026, 1, 1, 20, 30)), '8:30p');
    });
  });

  group('greetingFor', () {
    test('returns morning, afternoon, and evening by hour', () {
      expect(greetingFor(DateTime(2026, 1, 1, 6, 0)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 11, 59)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 12, 0)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 16, 59)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 17, 0)), 'Good evening');
      expect(greetingFor(DateTime(2026, 1, 1, 23, 30)), 'Good evening');
    });
  });

  group('sortTodayTasks', () {
    final now = DateTime(2026, 12, 17, 10, 0);

    Task makeTask({
      required String id,
      TaskPriority priority = TaskPriority.medium,
      DateTime? deadline,
      bool deadlineHasTime = false,
    }) {
      return Task(
        id: id,
        title: 'Task $id',
        priority: priority,
        deadline: deadline,
        deadlineHasTime: deadlineHasTime,
        createdAt: now,
      );
    }

    test('orders overdue first, then priority descending, then time ascending', () {
      final overdueLow = makeTask(
        id: 'overdue_low',
        priority: TaskPriority.low,
        deadline: DateTime(2026, 12, 16, 9, 0),
        deadlineHasTime: true,
      );
      final todayUrgentLate = makeTask(
        id: 'today_urgent_late',
        priority: TaskPriority.urgent,
        deadline: DateTime(2026, 12, 17, 20, 0),
        deadlineHasTime: true,
      );
      final todayUrgentEarly = makeTask(
        id: 'today_urgent_early',
        priority: TaskPriority.urgent,
        deadline: DateTime(2026, 12, 17, 14, 0),
        deadlineHasTime: true,
      );
      final todayHighNoTime = makeTask(
        id: 'today_high_notime',
        priority: TaskPriority.high,
        deadline: DateTime(2026, 12, 17),
        deadlineHasTime: false,
      );

      final sorted = sortTodayTasks(
        [todayHighNoTime, todayUrgentLate, overdueLow, todayUrgentEarly],
        now: now,
      );

      expect(
        sorted.map((t) => t.id).toList(),
        ['overdue_low', 'today_urgent_early', 'today_urgent_late', 'today_high_notime'],
      );
    });
  });

  group('HomeStats', () {
    test('exposes hasOverdue only when overdueCount > 0', () {
      const none = HomeStats(
        totalEntries: 10,
        streak: 3,
        characterCount: 2,
        tasksToday: 1,
        overdueCount: 0,
      );
      const some = HomeStats(
        totalEntries: 10,
        streak: 3,
        characterCount: 2,
        tasksToday: 3,
        overdueCount: 2,
      );
      expect(none.hasOverdue, isFalse);
      expect(some.hasOverdue, isTrue);
    });
  });
}

