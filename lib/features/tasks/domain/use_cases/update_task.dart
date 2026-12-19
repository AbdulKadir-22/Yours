import '../entities/task.dart';
import '../repositories/reminder_scheduler.dart';
import '../repositories/task_repository.dart';

class UpdateTask {
  const UpdateTask(this._repository, this._scheduler);

  final TaskRepository _repository;
  final ReminderScheduler _scheduler;

  Future<void> call(Task task) async {
    await _repository.upsert(task);
    if (task.isCompleted ||
        task.deadline == null ||
        task.reminderOffsetMinutes == null) {
      await _scheduler.cancel(task.id);
    } else {
      await _scheduler.schedule(task);
    }
  }
}

