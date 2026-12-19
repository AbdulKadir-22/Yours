import '../repositories/reminder_scheduler.dart';
import '../repositories/task_repository.dart';

class DeleteTask {
  const DeleteTask(this._repository, this._scheduler);

  final TaskRepository _repository;
  final ReminderScheduler _scheduler;

  Future<void> call(String taskId) async {
    await _scheduler.cancel(taskId);
    await _repository.delete(taskId);
  }
}

