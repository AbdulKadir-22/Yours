import '../entities/task.dart';
import '../repositories/reminder_scheduler.dart';
import '../repositories/task_repository.dart';

class RescheduleTask {
  const RescheduleTask(this._repository, this._scheduler);

  final TaskRepository _repository;
  final ReminderScheduler _scheduler;

  Future<void> call(
    Task task, {
    required DateTime? newDeadline,
    required bool hasTime,
  }) async {
    final updated = task.copyWith(
      deadline: newDeadline,
      clearDeadline: newDeadline == null,
      deadlineHasTime: hasTime,
    );
    await _repository.upsert(updated);
    if (updated.isCompleted ||
        updated.deadline == null ||
        updated.reminderOffsetMinutes == null) {
      await _scheduler.cancel(updated.id);
    } else {
      await _scheduler.schedule(updated);
    }
  }
}

