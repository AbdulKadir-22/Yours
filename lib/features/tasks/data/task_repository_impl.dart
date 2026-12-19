import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' as db;
import '../domain/entities/task.dart';
import '../domain/repositories/task_repository.dart';
import '../domain/utils/task_date_utils.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._db);

  final db.AppDatabase _db;

  @override
  Stream<List<Task>> watchTasksForDate(DateTime date) {
    final start = TaskDateUtils.dateOnly(date).millisecondsSinceEpoch;
    final end = TaskDateUtils.endOfDay(date).millisecondsSinceEpoch;
    final isToday = TaskDateUtils.isSameDay(date, DateTime.now());

    final query = _db.select(_db.tasks)
      ..where((t) {
        final inDateRange =
            t.deadlineAt.isBiggerOrEqualValue(start) &
            t.deadlineAt.isSmallerOrEqualValue(end);
        if (isToday) {
          final createdTodayNoDate =
              t.deadlineAt.isNull() &
              t.createdAt.isBiggerOrEqualValue(start) &
              t.createdAt.isSmallerOrEqualValue(end);
          return inDateRange | createdTodayNoDate;
        }
        return inDateRange;
      });

    return query.watch().asyncMap(_hydrateTasks);
  }

  @override
  Stream<List<Task>> watchAnytimeTasks() {
    final query = _db.select(_db.tasks)
      ..where((t) => t.deadlineAt.isNull());
    return query.watch().asyncMap(_hydrateTasks);
  }

  @override
  Stream<List<Task>> watchOverdue(DateTime now) {
    final nowMs = now.millisecondsSinceEpoch;
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            t.completedAt.isNull() &
            t.deadlineAt.isNotNull() &
            t.deadlineAt.isSmallerThanValue(nowMs),
      );
    return query.watch().asyncMap((rows) async {
      final hydrated = await _hydrateTasks(rows);
      return hydrated
          .where((t) => TaskDateUtils.isOverdue(t, now))
          .toList()
        ..sort(_compareTasks);
    });
  }

  @override
  Stream<List<TaskDaySummary>> watchDaySummaries(DateTime start, DateTime end) {
    final startMs = TaskDateUtils.dateOnly(start).millisecondsSinceEpoch;
    final endMs = TaskDateUtils.endOfDay(end).millisecondsSinceEpoch;

    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            t.deadlineAt.isNotNull() &
            t.deadlineAt.isBiggerOrEqualValue(startMs) &
            t.deadlineAt.isSmallerOrEqualValue(endMs),
      );

    return query.watch().map((rows) {
      final byDay = <DateTime, List<db.Task>>{};
      for (final row in rows) {
        if (row.deadlineAt == null) continue;
        final dt = DateTime.fromMillisecondsSinceEpoch(row.deadlineAt!);
        final day = TaskDateUtils.dateOnly(dt);
        byDay.putIfAbsent(day, () => []).add(row);
      }

      final summaries = <TaskDaySummary>[];
      var cursor = TaskDateUtils.dateOnly(start);
      final last = TaskDateUtils.dateOnly(end);
      while (!cursor.isAfter(last)) {
        final dayRows = byDay[cursor] ?? const [];
        final done = dayRows.where((r) => r.completedAt != null).length;
        summaries.add(
          TaskDaySummary(
            date: cursor,
            total: dayRows.length,
            done: done,
          ),
        );
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
      }
      return summaries;
    });
  }

  @override
  Future<Task?> getById(String id) async {
    final row = await (_db.select(_db.tasks)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    final hydrated = await _hydrateTasks([row]);
    return hydrated.firstOrNull;
  }

  @override
  Stream<Task?> watchById(String id) {
    final query = _db.select(_db.tasks)..where((t) => t.id.equals(id));
    return query.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final hydrated = await _hydrateTasks([row]);
      return hydrated.firstOrNull;
    });
  }

  @override
  Future<void> upsert(Task task) async {
    await _db.transaction(() async {
      await _db.into(_db.tasks).insertOnConflictUpdate(
            db.TasksCompanion(
              id: Value(task.id),
              title: Value(task.title),
              notes: Value(task.notes),
              priority: Value(task.priority.value),
              deadlineAt: Value(task.deadline?.millisecondsSinceEpoch),
              deadlineHasTime: Value(task.deadlineHasTime),
              completedAt: Value(task.completedAt?.millisecondsSinceEpoch),
              createdAt: Value(task.createdAt.millisecondsSinceEpoch),
              repeatType: Value(task.repeatRule.type.key),
              repeatWeekdays: Value(task.repeatRule.weekdaysBitmask),
              repeatInterval: Value(task.repeatRule.interval),
              reminderOffsetMin: Value(task.reminderOffsetMinutes),
              linkedEntryId: Value(task.linkedEntryId),
              sortOrder: Value(task.sortOrder),
            ),
          );

      // Sync subtasks
      await (_db.delete(_db.subtasks)
            ..where((s) => s.taskId.equals(task.id)))
          .go();
      for (var i = 0; i < task.subtasks.length; i++) {
        final sub = task.subtasks[i];
        await _db.into(_db.subtasks).insert(
              db.SubtasksCompanion(
                id: Value(sub.id),
                taskId: Value(task.id),
                title: Value(sub.title),
                isDone: Value(sub.isDone),
                sortOrder: Value(i),
              ),
            );
      }

      // Sync task_characters
      await (_db.delete(_db.taskCharacters)
            ..where((tc) => tc.taskId.equals(task.id)))
          .go();
      for (final charId in task.characterIds.toSet()) {
        await _db.into(_db.taskCharacters).insert(
              db.TaskCharactersCompanion(
                taskId: Value(task.id),
                characterId: Value(charId),
              ),
            );
      }
    });
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.tasks)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> toggleComplete(String id, {DateTime? completedAt}) async {
    await (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
      db.TasksCompanion(
        completedAt: Value(completedAt?.millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<void> toggleSubtask(String subtaskId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.subtasks)
            ..where((s) => s.id.equals(subtaskId)))
          .getSingleOrNull();
      if (row == null) return;

      final nextDone = !row.isDone;
      await (_db.update(_db.subtasks)..where((s) => s.id.equals(subtaskId)))
          .write(db.SubtasksCompanion(isDone: Value(nextDone)));

      final siblings = await (_db.select(_db.subtasks)
            ..where((s) => s.taskId.equals(row.taskId)))
          .get();
      final allDone = siblings.isNotEmpty && siblings.every((s) => s.isDone);

      final taskRow = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(row.taskId)))
          .getSingleOrNull();
      if (taskRow == null) return;

      await (_db.update(_db.tasks)..where((t) => t.id.equals(row.taskId)))
          .write(
        db.TasksCompanion(
          completedAt: Value(
            allDone ? DateTime.now().millisecondsSinceEpoch : null,
          ),
          sortOrder: Value(taskRow.sortOrder),
        ),
      );
    });
  }

  @override
  Future<void> reorder(List<String> taskIds) async {
    await _db.transaction(() async {
      for (var i = 0; i < taskIds.length; i++) {
        await (_db.update(_db.tasks)..where((t) => t.id.equals(taskIds[i])))
            .write(db.TasksCompanion(sortOrder: Value(i)));
      }
    });
  }

  @override
  Future<void> clearCompletedForDate(DateTime date) async {
    final start = TaskDateUtils.dateOnly(date).millisecondsSinceEpoch;
    final end = TaskDateUtils.endOfDay(date).millisecondsSinceEpoch;
    await (_db.delete(_db.tasks)
          ..where(
            (t) =>
                t.completedAt.isNotNull() &
                t.deadlineAt.isBiggerOrEqualValue(start) &
                t.deadlineAt.isSmallerOrEqualValue(end),
          ))
        .go();
  }

  @override
  Stream<List<Task>> tasksForCharacter(String characterId) {
    final query = _db.select(_db.tasks).join([
      innerJoin(
        _db.taskCharacters,
        _db.taskCharacters.taskId.equalsExp(_db.tasks.id),
      ),
    ])
      ..where(_db.taskCharacters.characterId.equals(characterId));

    return query.watch().asyncMap((rows) async {
      final taskRows = rows.map((r) => r.readTable(_db.tasks)).toList();
      return _hydrateTasks(taskRows);
    });
  }

  @override
  Stream<List<Task>> tasksForEntry(String entryId) {
    final query = _db.select(_db.tasks)
      ..where((t) => t.linkedEntryId.equals(entryId));
    return query.watch().asyncMap(_hydrateTasks);
  }

  @override
  Future<List<Task>> getAllTasks() async {
    final rows = await _db.select(_db.tasks).get();
    return _hydrateTasks(rows);
  }

  @override
  Future<List<Task>> getUnfinishedDueTodayOrOverdue(DateTime now) async {
    final endToday = TaskDateUtils.endOfDay(now).millisecondsSinceEpoch;
    final rows = await (_db.select(_db.tasks)
          ..where(
            (t) =>
                t.completedAt.isNull() &
                t.deadlineAt.isNotNull() &
                t.deadlineAt.isSmallerOrEqualValue(endToday),
          ))
        .get();
    return _hydrateTasks(rows);
  }

  Future<List<Task>> _hydrateTasks(List<db.Task> rows) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();

    final subtaskRows = await (_db.select(_db.subtasks)
          ..where((s) => s.taskId.isIn(ids))
          ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
        .get();

    final charRows = await (_db.select(_db.taskCharacters)
          ..where((tc) => tc.taskId.isIn(ids)))
        .get();

    final subtasksByTask = <String, List<Subtask>>{};
    for (final s in subtaskRows) {
      subtasksByTask.putIfAbsent(s.taskId, () => []).add(
            Subtask(
              id: s.id,
              taskId: s.taskId,
              title: s.title,
              isDone: s.isDone,
              sortOrder: s.sortOrder,
            ),
          );
    }

    final charsByTask = <String, List<String>>{};
    for (final tc in charRows) {
      charsByTask.putIfAbsent(tc.taskId, () => []).add(tc.characterId);
    }

    final result = rows.map((r) {
      return Task(
        id: r.id,
        title: r.title,
        notes: r.notes,
        priority: TaskPriority.fromValue(r.priority),
        deadline: r.deadlineAt != null
            ? DateTime.fromMillisecondsSinceEpoch(r.deadlineAt!)
            : null,
        deadlineHasTime: r.deadlineHasTime,
        completedAt: r.completedAt != null
            ? DateTime.fromMillisecondsSinceEpoch(r.completedAt!)
            : null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r.createdAt),
        repeatRule: RepeatRule(
          type: RepeatType.fromKey(r.repeatType),
          weekdays: RepeatRule.weekdaysFromBitmask(r.repeatWeekdays),
          interval: r.repeatInterval,
        ),
        reminderOffsetMinutes: r.reminderOffsetMin,
        characterIds: charsByTask[r.id] ?? const [],
        linkedEntryId: r.linkedEntryId,
        subtasks: subtasksByTask[r.id] ?? const [],
        sortOrder: r.sortOrder,
      );
    }).toList();

    result.sort(_compareTasks);
    return result;
  }

  static int _compareTasks(Task a, Task b) {
    if (a.isCompleted != b.isCompleted) {
      return a.isCompleted ? 1 : -1;
    }
    final priorityCmp = b.priority.value.compareTo(a.priority.value);
    if (priorityCmp != 0) return priorityCmp;

    if (a.deadline != null && b.deadline != null) {
      final timeCmp = a.deadline!.compareTo(b.deadline!);
      if (timeCmp != 0) return timeCmp;
    } else if (a.deadline != null) {
      return -1;
    } else if (b.deadline != null) {
      return 1;
    }

    return a.sortOrder.compareTo(b.sortOrder);
  }
}

