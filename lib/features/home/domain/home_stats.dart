/// Aggregated statistics displayed on the Home screen.
class HomeStats {
  const HomeStats({
    required this.totalEntries,
    required this.streak,
    required this.characterCount,
  });

  final int totalEntries;
  final int streak;
  final int characterCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeStats &&
          runtimeType == other.runtimeType &&
          totalEntries == other.totalEntries &&
          streak == other.streak &&
          characterCount == other.characterCount;

  @override
  int get hashCode => Object.hash(totalEntries, streak, characterCount);
}

