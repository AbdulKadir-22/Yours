/// Aggregated statistics displayed on the Home screen.
class HomeStats {
  const HomeStats({
    required this.totalEntries,
    required this.streak,
    required this.characterCount,
    this.tasksToday = 0,
    this.overdueCount = 0,
  });

  final int totalEntries;
  final int streak;
  final int characterCount;
  final int tasksToday;
  final int overdueCount;

  bool get hasOverdue => overdueCount > 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeStats &&
          runtimeType == other.runtimeType &&
          totalEntries == other.totalEntries &&
          streak == other.streak &&
          characterCount == other.characterCount &&
          tasksToday == other.tasksToday &&
          overdueCount == other.overdueCount;

  @override
  int get hashCode => Object.hash(
        totalEntries,
        streak,
        characterCount,
        tasksToday,
        overdueCount,
      );
}

