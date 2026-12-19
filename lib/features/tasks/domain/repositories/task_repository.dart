import '../entities/task.dart';

abstract interface class TaskRepository {
  Stream<List<Task>> watchTasksForDate(DateTime date);

  Stream<List<Task>> watchAnytimeTasks();

  Stream<List<Task>> watchOverdue(DateTime now);

  Stream<List<TaskDaySummary>> watchDaySummaries(DateTime start, DateTime end);

  Future<Task?> getById(String id);

  Stream<Task?> watchById(String id);

  Future<void> upsert(Task task);

  Future<void> delete(String id);

  Future<void> toggleComplete(String id, {DateTime? completedAt});

  Future<void> toggleSubtask(String subtaskId);

  Future<void> reorder(List<String> taskIds);

  Future<void> clearCompletedForDate(DateTime date);

  Stream<List<Task>> tasksForCharacter(String characterId);

  Stream<List<Task>> tasksForEntry(String entryId);

  Future<List<Task>> getAllTasks();

  Future<List<Task>> getUnfinishedDueTodayOrOverdue(DateTime now);
}

