import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

/// In-memory mock implementation of [ProfileRepository].
/// Starts with null so OnboardingScreen is shown on first launch.
class MockProfileRepository implements ProfileRepository {
  UserProfile? _profile;

  @override
  Future<UserProfile?> getProfile() async {
    return _profile;
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
  }
}

