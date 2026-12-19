import 'package:flutter/foundation.dart';

enum TaskPriority {
  low(0, 'Low'),
  medium(1, 'Medium'),
  high(2, 'High'),
  urgent(3, 'Urgent');

  const TaskPriority(this.value, this.label);
  final int value;
  final String label;

  static TaskPriority fromValue(int value) {
    return TaskPriority.values.firstWhere(
      (p) => p.value == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

enum RepeatType {
  none('none', 'Does not repeat'),
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  custom('custom', 'Custom');

  const RepeatType(this.key, this.label);
  final String key;
  final String label;

  static RepeatType fromKey(String key) {
    return RepeatType.values.firstWhere(
      (t) => t.key == key,
      orElse: () => RepeatType.none,
    );
  }
}

@immutable
class RepeatRule {
  const RepeatRule({
    this.type = RepeatType.none,
    this.weekdays = const {},
    this.interval = 1,
  });

  final RepeatType type;
  /// ISO weekdays 1 (Mon) .. 7 (Sun).
  final Set<int> weekdays;
  final int interval;

  bool get isRepeating => type != RepeatType.none;

  int get weekdaysBitmask {
    var mask = 0;
    for (final day in weekdays) {
      if (day >= 1 && day <= 7) {
        mask |= 1 << (day - 1);
      }
    }
    return mask;
  }

  static Set<int> weekdaysFromBitmask(int mask) {
    final days = <int>{};
    for (var i = 0; i < 7; i++) {
      if ((mask & (1 << i)) != 0) {
        days.add(i + 1);
      }
    }
    return days;
  }

  RepeatRule copyWith({
    RepeatType? type,
    Set<int>? weekdays,
    int? interval,
  }) {
    return RepeatRule(
      type: type ?? this.type,
      weekdays: weekdays ?? this.weekdays,
      interval: interval ?? this.interval,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RepeatRule &&
        other.type == type &&
        setEquals(other.weekdays, weekdays) &&
        other.interval == interval;
  }

  @override
  int get hashCode => Object.hash(type, Object.hashAll(weekdays), interval);
}

enum TaskFilter {
  all('All'),
  highPriority('High priority'),
  linked('Linked'),
  repeating('Repeating');

  const TaskFilter(this.label);
  final String label;
}

@immutable
class Subtask {
  const Subtask({
    required this.id,
    required this.taskId,
    required this.title,
    this.isDone = false,
    this.sortOrder = 0,
  });

  final String id;
  final String taskId;
  final String title;
  final bool isDone;
  final int sortOrder;

  Subtask copyWith({
    String? id,
    String? taskId,
    String? title,
    bool? isDone,
    int? sortOrder,
  }) {
    return Subtask(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Subtask &&
        other.id == id &&
        other.taskId == taskId &&
        other.title == title &&
        other.isDone == isDone &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(id, taskId, title, isDone, sortOrder);
}

@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    this.notes = '',
    this.priority = TaskPriority.medium,
    this.deadline,
    this.deadlineHasTime = false,
    this.completedAt,
    required this.createdAt,
    this.repeatRule = const RepeatRule(),
    this.reminderOffsetMinutes,
    this.characterIds = const [],
    this.linkedEntryId,
    this.subtasks = const [],
    this.sortOrder = 0,
  });

  final String id;
  final String title;
  final String notes;
  final TaskPriority priority;
  final DateTime? deadline;
  final bool deadlineHasTime;
  final DateTime? completedAt;
  final DateTime createdAt;
  final RepeatRule repeatRule;
  final int? reminderOffsetMinutes;
  final List<String> characterIds;
  final String? linkedEntryId;
  final List<Subtask> subtasks;
  final int sortOrder;

  bool get isCompleted => completedAt != null;

  Task copyWith({
    String? id,
    String? title,
    String? notes,
    TaskPriority? priority,
    DateTime? deadline,
    bool clearDeadline = false,
    bool? deadlineHasTime,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    RepeatRule? repeatRule,
    int? reminderOffsetMinutes,
    bool clearReminder = false,
    List<String>? characterIds,
    String? linkedEntryId,
    bool clearLinkedEntry = false,
    List<Subtask>? subtasks,
    int? sortOrder,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      priority: priority ?? this.priority,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      deadlineHasTime: deadlineHasTime ?? this.deadlineHasTime,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      repeatRule: repeatRule ?? this.repeatRule,
      reminderOffsetMinutes: clearReminder
          ? null
          : (reminderOffsetMinutes ?? this.reminderOffsetMinutes),
      characterIds: characterIds ?? this.characterIds,
      linkedEntryId:
          clearLinkedEntry ? null : (linkedEntryId ?? this.linkedEntryId),
      subtasks: subtasks ?? this.subtasks,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Task &&
        other.id == id &&
        other.title == title &&
        other.notes == notes &&
        other.priority == priority &&
        other.deadline == deadline &&
        other.deadlineHasTime == deadlineHasTime &&
        other.completedAt == completedAt &&
        other.createdAt == createdAt &&
        other.repeatRule == repeatRule &&
        other.reminderOffsetMinutes == reminderOffsetMinutes &&
        listEquals(other.characterIds, characterIds) &&
        other.linkedEntryId == linkedEntryId &&
        listEquals(other.subtasks, subtasks) &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        notes,
        priority,
        deadline,
        deadlineHasTime,
        completedAt,
        createdAt,
        repeatRule,
        reminderOffsetMinutes,
        Object.hashAll(characterIds),
        linkedEntryId,
        Object.hashAll(subtasks),
        sortOrder,
      );
}

@immutable
class TaskDaySummary {
  const TaskDaySummary({
    required this.date,
    required this.total,
    required this.done,
  });

  final DateTime date;
  final int total;
  final int done;

  bool get hasTasks => total > 0;
}

@immutable
class TaskStats {
  const TaskStats({
    required this.dueToday,
    required this.overdueCount,
    required this.completedThisWeek,
    required this.completionStreak,
  });

  final int dueToday;
  final int overdueCount;
  final int completedThisWeek;
  final int completionStreak;

  static const empty = TaskStats(
    dueToday: 0,
    overdueCount: 0,
    completedThisWeek: 0,
    completionStreak: 0,
  );
}

