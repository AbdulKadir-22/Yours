import 'package:diary/app/theme/app_theme.dart';
import 'package:diary/features/entries/domain/journal_entry.dart';
import 'package:diary/features/home/domain/home_stats.dart';
import 'package:diary/features/home/presentation/providers/home_provider.dart';
import 'package:diary/features/home/presentation/screens/home_screen.dart';
import 'package:diary/features/home/presentation/widgets/streak_pill.dart';
import 'package:diary/features/home/presentation/widgets/today_task_row.dart';
import 'package:diary/features/profile/domain/user_profile.dart';
import 'package:diary/features/profile/presentation/providers/profile_provider.dart';
import 'package:diary/features/tasks/domain/entities/task.dart';
import 'package:diary/features/tasks/domain/repositories/reminder_scheduler.dart';
import 'package:diary/features/tasks/domain/repositories/task_repository.dart';
import 'package:diary/features/tasks/domain/use_cases/complete_task.dart';
import 'package:diary/features/tasks/presentation/providers/task_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCompleteTask extends CompleteTask {
  _FakeCompleteTask() : super(_NoopTaskRepository(), _NoopReminderScheduler());

  Task? lastCompleted;

  @override
  Future<void> call(
    Task task, {
    String Function()? idGenerator,
  }) async {
    lastCompleted = task;
  }
}

class _NoopTaskRepository implements TaskRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopReminderScheduler implements ReminderScheduler {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final now = DateTime(2026, 12, 17, 10, 0);

  List<Task> sampleTasks() => [
        for (var i = 1; i <= 4; i++)
          Task(
            id: 't$i',
            title: 'Task $i',
            priority: TaskPriority.high,
            deadline: DateTime(2026, 12, 17, 12 + i, 0),
            deadlineHasTime: true,
            createdAt: now,
          ),
      ];

  List<JournalEntry> sampleEntries() => [
        JournalEntry(
          id: 'e1',
          date: DateTime(2026, 12, 16),
          title: 'Trip to Kyoto, Japan',
          body: 'Walked through Arashiyama at dawn.',
        ),
        JournalEntry(
          id: 'e2',
          date: DateTime(2026, 12, 14),
          title: 'Late Rain & Oolong Tea',
          body: 'Spent the evening clearing out old notebooks.',
        ),
      ];

  Widget buildSubject({
    required HomeViewModel vm,
    _FakeCompleteTask? fakeComplete,
  }) {
    return ProviderScope(
      overrides: [
        profileProvider.overrideWith(
          (ref) => Stream.value(const UserProfile(name: 'Grace')),
        ),
        homeViewModelProvider.overrideWithValue(AsyncValue.data(vm)),
        if (fakeComplete != null)
          completeTaskUseCaseProvider.overrideWithValue(fakeComplete),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const HomeScreen(),
      ),
    );
  }

  testWidgets('renders 3 KPI cards, streak pill in header, and 3 task rows max',
      (tester) async {
    final vm = HomeViewModel(
      stats: const HomeStats(
        totalEntries: 128,
        streak: 12,
        characterCount: 9,
        tasksToday: 3,
        overdueCount: 2,
      ),
      todayTasks: sampleTasks().take(3).toList(),
      recentEntries: sampleEntries(),
    );

    await tester.pumpWidget(buildSubject(vm: vm));
    await tester.pumpAndSettle();

    expect(find.byType(StreakPill), findsOneWidget);
    expect(find.text('12d'), findsOneWidget);
    expect(find.text('Entries'), findsOneWidget);
    expect(find.text('Tasks today'), findsOneWidget);
    expect(find.text('2 overdue'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.byType(TodayTaskRow), findsNWidgets(3));
    expect(find.text('Trip to Kyoto, Japan'), findsOneWidget);
  });

  testWidgets('tapping task checkbox completes task and shows undo snackbar',
      (tester) async {
    final fakeComplete = _FakeCompleteTask();
    final tasks = sampleTasks().take(1).toList();
    final vm = HomeViewModel(
      stats: const HomeStats(
        totalEntries: 10,
        streak: 1,
        characterCount: 1,
        tasksToday: 1,
        overdueCount: 0,
      ),
      todayTasks: tasks,
      recentEntries: sampleEntries(),
    );

    await tester.pumpWidget(buildSubject(vm: vm, fakeComplete: fakeComplete));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel("Mark 'Task 1' as done"));
    await tester.pumpAndSettle();

    expect(fakeComplete.lastCompleted?.id, 't1');
    expect(find.text('Task completed'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('renders empty today-tasks state', (tester) async {
    final vm = HomeViewModel(
      stats: const HomeStats(
        totalEntries: 0,
        streak: 0,
        characterCount: 0,
        tasksToday: 0,
        overdueCount: 0,
      ),
      todayTasks: const [],
      recentEntries: const [],
    );

    await tester.pumpWidget(buildSubject(vm: vm));
    await tester.pumpAndSettle();

    expect(find.text('Nothing planned today.'), findsOneWidget);
    expect(find.text('Add task'), findsOneWidget);
  });

  testWidgets('no overflow at text scale 2.0 on 360x640 screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final vm = HomeViewModel(
      stats: const HomeStats(
        totalEntries: 128,
        streak: 12,
        characterCount: 9,
        tasksToday: 3,
        overdueCount: 2,
      ),
      todayTasks: sampleTasks().take(3).toList(),
      recentEntries: sampleEntries(),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: buildSubject(vm: vm),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

