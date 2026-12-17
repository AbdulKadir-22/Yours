import 'user_profile.dart';

/// Repository interface for reading and persisting the user's profile.
abstract interface class ProfileRepository {
  Future<UserProfile?> getProfile();
  Future<void> saveProfile(UserProfile profile);
}

