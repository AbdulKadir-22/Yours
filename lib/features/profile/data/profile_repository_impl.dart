import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._db);

  final AppDatabase _db;

  static const _nameKey = 'profile_name';
  static const _avatarKey = 'profile_avatar_path';

  @override
  Future<UserProfile?> getProfile() async {
    final rows = await (_db.select(_db.appSettings)
          ..where((t) => t.key.isIn([_nameKey, _avatarKey])))
        .get();
    final map = {for (final r in rows) r.key: r.value};
    final name = map[_nameKey];
    if (name == null || name.isEmpty) return null;
    final avatar = map[_avatarKey];
    return UserProfile(
      name: name,
      avatarPath: (avatar == null || avatar.isEmpty) ? null : avatar,
    );
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    await _db.transaction(() async {
      await _db.into(_db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: _nameKey, value: profile.name),
          );
      await _db.into(_db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: _avatarKey,
              value: profile.avatarPath ?? '',
            ),
          );
    });
  }
}

