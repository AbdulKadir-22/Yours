import '../entities/task.dart';

enum ReminderPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
}

abstract interface class ReminderScheduler {
  Future<void> initialize({
    required void Function(String payload) onNotificationTap,
  });

  Future<void> schedule(Task task);

  Future<void> cancel(String taskId);

  Future<void> rescheduleAll(List<Task> tasks);

  Future<void> cancelAll();

  Future<void> scheduleEveningReview({
    required int hour,
    required int minute,
  });

  Future<void> cancelEveningReview();

  Future<ReminderPermissionStatus> getPermissionStatus();

  Future<ReminderPermissionStatus> requestPermission();

  Future<bool> canScheduleExactAlarms();

  Future<void> openSystemSettings();
}

