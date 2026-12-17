/// Useful Dart extensions for dates and strings.
extension DateTimeX on DateTime {
  /// Returns a [DateTime] normalized to midnight (local).
  DateTime get dateOnly => DateTime(year, month, day);
}

extension StringX on String {
  /// Returns null if the trimmed string is empty.
  String? get nullIfBlank {
    final trimmed = trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

