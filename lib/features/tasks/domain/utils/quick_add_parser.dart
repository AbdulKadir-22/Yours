import '../entities/task.dart';
import 'task_date_utils.dart';

class QuickAddResult {
  const QuickAddResult({
    required this.title,
    this.deadline,
    this.priority = TaskPriority.medium,
  });

  final String title;
  final DateTime? deadline;
  final TaskPriority priority;
}

/// Pure function that parses natural quick-add input like:
/// "Buy milk tomorrow !high" -> title: "Buy milk", deadline: tomorrow, priority: high.
QuickAddResult parseQuickAdd(String input, {DateTime? now}) {
  final reference = TaskDateUtils.dateOnly(now ?? DateTime.now());
  var working = input.trim();
  var priority = TaskPriority.medium;
  DateTime? deadline;

  // Priority tokens: !low, !med, !medium, !high, !urgent
  final priorityRegex = RegExp(
    r'(?:^|\s)!(low|med|medium|high|urgent)(?=\s|$)',
    caseSensitive: false,
  );
  final priorityMatch = priorityRegex.firstMatch(working);
  if (priorityMatch != null) {
    final token = priorityMatch.group(1)!.toLowerCase();
    priority = switch (token) {
      'low' => TaskPriority.low,
      'med' || 'medium' => TaskPriority.medium,
      'high' => TaskPriority.high,
      'urgent' => TaskPriority.urgent,
      _ => TaskPriority.medium,
    };
    working = working.replaceRange(priorityMatch.start, priorityMatch.end, ' ');
  }

  // Date tokens: today, tomorrow, next week
  final dateRegex = RegExp(
    r'(?:^|\s)(today|tomorrow|next\s+week)(?=\s|$)',
    caseSensitive: false,
  );
  final dateMatch = dateRegex.firstMatch(working);
  if (dateMatch != null) {
    final token = dateMatch.group(1)!.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    deadline = switch (token) {
      'today' => reference,
      'tomorrow' => DateTime(reference.year, reference.month, reference.day + 1),
      'next week' => DateTime(reference.year, reference.month, reference.day + 7),
      _ => null,
    };
    working = working.replaceRange(dateMatch.start, dateMatch.end, ' ');
  }

  final cleanedTitle = working.replaceAll(RegExp(r'\s+'), ' ').trim();
  return QuickAddResult(
    title: cleanedTitle,
    deadline: deadline,
    priority: priority,
  );
}

