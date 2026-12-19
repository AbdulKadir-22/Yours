import 'package:intl/intl.dart';

/// Date formatting helpers for journal entries and character metadata.
abstract final class DateFormatter {
  static final DateFormat _entryDate = DateFormat('d MMM yyyy');
  static final DateFormat _weekday = DateFormat('EEEE');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _shortDate = DateFormat('MMM d, yyyy');

  /// e.g. "16 Jul 2023 · Sunday"
  static String entryDateWithWeekday(DateTime date) {
    return '${_entryDate.format(date)} · ${_weekday.format(date)}';
  }

  /// e.g. "16 Jul 2023"
  static String entryDate(DateTime date) => _entryDate.format(date);

  /// e.g. "Sunday · 1:45 PM"
  static String weekdayAndTime(DateTime date) {
    return '${_weekday.format(date)} · ${_time.format(date)}';
  }

  /// e.g. "Jul 16, 2023"
  static String shortDate(DateTime date) => _shortDate.format(date);
}

/// Formats [time] in compact 12-hour form, e.g. "6:00p", "8:30p", "12:00p", "9:00a".
String formatCompactTime(DateTime time) {
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.hour < 12 ? 'a' : 'p';
  return '$hour12:$minute$period';
}

/// Returns a time-of-day greeting for [now].
String greetingFor(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

