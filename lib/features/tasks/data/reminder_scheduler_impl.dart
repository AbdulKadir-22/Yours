import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../domain/entities/task.dart';
import '../domain/repositories/reminder_scheduler.dart';

class ReminderSchedulerImpl implements ReminderScheduler {
  ReminderSchedulerImpl({
    required Future<bool> Function() showTaskTitlesInNotifications,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _showTaskTitles = showTaskTitlesInNotifications,
        _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final Future<bool> Function() _showTaskTitles;
  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'task_reminders';
  static const _channelName = 'Task reminders';
  static const _channelDesc = 'Offline local reminders for your tasks';
  static const _eveningReviewId = 999999;

  bool _initialized = false;

  /// Deterministic 31-bit positive integer ID from [taskId] (FNV-1a).
  static int notificationIdForTask(String taskId) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < taskId.length; i++) {
      hash ^= taskId.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  @override
  Future<void> initialize({
    required void Function(String payload) onNotificationTap,
  }) async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final tzName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      ),
      onDidReceiveNotificationResponse: (details) {
        final payload = details.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationTap(payload);
        }
      },
    );

    _initialized = true;
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await initialize(onNotificationTap: (_) {});
    }
  }

  @override
  Future<void> schedule(Task task) async {
    await _ensureInitialized();
    if (task.isCompleted ||
        task.deadline == null ||
        task.reminderOffsetMinutes == null) {
      await cancel(task.id);
      return;
    }

    final triggerTime = task.deadline!.subtract(
      Duration(minutes: task.reminderOffsetMinutes!),
    );
    if (triggerTime.isBefore(DateTime.now())) {
      return;
    }

    final showTitle = await _showTaskTitles();
    final body = showTitle ? task.title : 'You have a task due';
    final scheduleMode = await _resolveScheduleMode();

    await _plugin.zonedSchedule(
      notificationIdForTask(task.id),
      'Yours',
      body,
      tz.TZDateTime.from(triggerTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: '/tasks/${task.id}',
    );
  }

  @override
  Future<void> cancel(String taskId) async {
    await _ensureInitialized();
    await _plugin.cancel(notificationIdForTask(taskId));
  }

  @override
  Future<void> rescheduleAll(List<Task> tasks) async {
    await cancelAll();
    for (final task in tasks) {
      if (!task.isCompleted &&
          task.deadline != null &&
          task.reminderOffsetMinutes != null) {
        await schedule(task);
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }

  @override
  Future<void> scheduleEveningReview({
    required int hour,
    required int minute,
  }) async {
    await _ensureInitialized();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final scheduleMode = await _resolveScheduleMode();

    await _plugin.zonedSchedule(
      _eveningReviewId,
      'Evening review',
      'Review unfinished tasks and reflect on your day',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'evening_review',
    );
  }

  @override
  Future<void> cancelEveningReview() async {
    await _ensureInitialized();
    await _plugin.cancel(_eveningReviewId);
  }

  @override
  Future<ReminderPermissionStatus> getPermissionStatus() async {
    final status = await Permission.notification.status;
    if (status.isGranted) return ReminderPermissionStatus.granted;
    if (status.isPermanentlyDenied) {
      return ReminderPermissionStatus.permanentlyDenied;
    }
    return ReminderPermissionStatus.denied;
  }

  @override
  Future<ReminderPermissionStatus> requestPermission() async {
    final status = await Permission.notification.request();
    if (status.isGranted) return ReminderPermissionStatus.granted;
    if (status.isPermanentlyDenied) {
      return ReminderPermissionStatus.permanentlyDenied;
    }
    return ReminderPermissionStatus.denied;
  }

  @override
  Future<bool> canScheduleExactAlarms() async {
    final status = await Permission.scheduleExactAlarm.status;
    return status.isGranted;
  }

  @override
  Future<void> openSystemSettings() async {
    await openAppSettings();
  }

  Future<AndroidScheduleMode> _resolveScheduleMode() async {
    final exact = await canScheduleExactAlarms();
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }
}

