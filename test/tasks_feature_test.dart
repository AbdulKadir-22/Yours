import 'package:flutter_test/flutter_test.dart';
import 'package:yours/core/database/app_database.dart' as db;
import 'package:yours/features/tasks/data/reminder_scheduler_impl.dart';
import 'package:yours/features/tasks/domain/entities/task.dart';
import 'package:yours/features/tasks/domain/use_cases/compute_task_stats.dart';
import 'package:yours/features/tasks/domain/utils/quick_add_parser.dart';
import 'package:yours/features/tasks/domain/utils/task_date_utils.dart';

void main() {
  group('QuickAddParser', () {
    final now = DateTime(2026, 12, 17, 10, 0);

    test('parses title, tomorrow, and !high priority', () {
      final result = parseQuickAdd('Buy milk tomorrow !high', now: now);
      expect(result.title, 'Buy milk');
      expect(result.deadline, DateTime(2026, 12, 18));
      expect(result.priority, TaskPriority.high);
    });

    test('parses next week and !urgent', () {
      final result = parseQuickAdd('!urgent Submit report next week', now: now);
      expect(result.title, 'Submit report');
      expect(result.deadline, DateTime(2026, 12, 24));
      expect(result.priority, TaskPriority.urgent);
    });
  });

  group('TaskDateUtils', () {
    test('nextOccurrence advances daily across month end', () {
      final task = Task(
        id: '1',
        title: 'Daily',
        deadline: DateTime(2026, 1, 31, 9, 0),
        deadlineHasTime: true,
        createdAt: DateTime(2026, 1, 1),
        repeatRule: const RepeatRule(type: RepeatType.daily, interval: 1),
      );
      final next = TaskDateUtils.nextOccurrence(task, DateTime(2026, 1, 31));
      expect(next, DateTime(2026, 2, 1, 9, 0));
    });

    test('isOverdue respects date-only vs timed deadlines', () {
      final now = DateTime(2026, 12, 17, 14, 0);
      final dateOnlyToday = Task(
        id: '1',
        title: 'Today',
        deadline: DateTime(2026, 12, 17),
        deadlineHasTime: false,
        createdAt: now,
      );
      final timedEarlier = Task(
        id: '2',
        title: 'Earlier',
        deadline: DateTime(2026, 12, 17, 10, 0),
        deadlineHasTime: true,
        createdAt: now,
      );
      expect(TaskDateUtils.isOverdue(dateOnlyToday, now), isFalse);
      expect(TaskDateUtils.isOverdue(timedEarlier, now), isTrue);
    });
  });

  group('ComputeTaskStats', () {
    test('computes dueToday, overdueCount, and streak', () {
      final now = DateTime(2026, 12, 17, 15, 0);
      final tasks = [
        Task(
          id: '1',
          title: 'Due today',
          deadline: DateTime(2026, 12, 17, 18, 0),
          deadlineHasTime: true,
          createdAt: now,
        ),
        Task(
          id: '2',
          title: 'Overdue',
          deadline: DateTime(2026, 12, 16, 12, 0),
          deadlineHasTime: true,
          createdAt: now,
        ),
        Task(
          id: '3',
          title: 'Done today',
          completedAt: DateTime(2026, 12, 17, 9, 0),
          createdAt: now,
        ),
      ];
      final stats = const ComputeTaskStats().call(tasks, now: now);
      expect(stats.dueToday, 1);
      expect(stats.overdueCount, 1);
      expect(stats.completedThisWeek, 1);
      expect(stats.completionStreak, 1);
    });
  });

  group('ReminderSchedulerImpl', () {
    test('produces deterministic positive 31-bit notification IDs', () {
      final id1 = ReminderSchedulerImpl.notificationIdForTask('task_abc_123');
      final id2 = ReminderSchedulerImpl.notificationIdForTask('task_abc_123');
      final id3 = ReminderSchedulerImpl.notificationIdForTask('task_xyz_456');
      expect(id1, equals(id2));
      expect(id1, isNot(equals(id3)));
      expect(id1, greaterThan(0));
    });
  });

  group('Database v2', () {
    test('opens in-memory v2 database with tasks_fts', () async {
      final database = db.AppDatabase.inMemory();
      addTearDown(database.close);
      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='tasks_fts'",
          )
          .get();
      expect(tables, isNotEmpty);
    });
  });
}

