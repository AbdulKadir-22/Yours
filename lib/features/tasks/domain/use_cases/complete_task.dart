import '../entities/task.dart';
import '../repositories/reminder_scheduler.dart';
import '../repositories/task_repository.dart';
import '../utils/task_date_utils.dart';

class CompleteTask {
  const CompleteTask(this._repository, this._scheduler);

  final TaskRepository _repository;
  final ReminderScheduler _scheduler;

  /// Completes [task]. If [task] is repeating and is being marked done,
  /// creates the next occurrence with a new [nextId] and schedules its reminder.
  Future<Task?> call(
    Task task, {
    required String Function() idGenerator,
    DateTime? now,
  }) async {
    final completedAt = now ?? DateTime.now();
    final isCompleting = !task.isCompleted;

    await _repository.toggleComplete(
      task.id,
      completedAt: isCompleting ? completedAt : null,
    );

    if (!isCompleting) {
      // Un-completing: reschedule if needed
      if (task.deadline != null && task.reminderOffsetMinutes != null) {
        await _scheduler.schedule(task.copyWith(clearCompletedAt: true));
      }
      return null;
    }

    await _scheduler.cancel(task.id);

    if (!task.repeatRule.isRepeating) return null;

    final nextDeadline = TaskDateUtils.nextOccurrence(task, completedAt);
    if (nextDeadline == null) return null;

    final nextId = '${task.id}_r_${nextDeadline.millisecondsSinceEpoch}';
    final nextTask = Task(
      id: nextId,
      title: task.title,
      notes: task.notes,
      priority: task.priority,
      deadline: nextDeadline,
      deadlineHasTime: task.deadlineHasTime,
      createdAt: completedAt,
      repeatRule: task.repeatRule,
      reminderOffsetMinutes: task.reminderOffsetMinutes,
      characterIds: task.characterIds,
      linkedEntryId: task.linkedEntryId,
      subtasks: task.subtasks
          .asMap()
          .entries
          .map(
            (e) => Subtask(
              id: '${nextId}_s_${e.key}',
              taskId: nextId,
              title: e.value.title,
              isDone: false,
              sortOrder: e.value.sortOrder,
            ),
          )
          .toList(),
      sortOrder: task.sortOrder,
    );

    await _repository.upsert(nextTask);
    if (nextTask.reminderOffsetMinutes != null) {
      await _scheduler.schedule(nextTask);
    }
    return nextTask;
  }
}

