/// Immutable user profile entity.
class UserProfile {
  const UserProfile({
    required this.name,
    this.avatarPath,
  });

  final String name;
  final String? avatarPath;

  UserProfile copyWith({
    String? name,
    String? avatarPath,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          avatarPath == other.avatarPath;

  @override
  int get hashCode => Object.hash(name, avatarPath);
}

