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

