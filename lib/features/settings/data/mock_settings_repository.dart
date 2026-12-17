import '../domain/settings_repository.dart';

/// In-memory mock implementation of [SettingsRepository].
class MockSettingsRepository implements SettingsRepository {
  bool _appLockEnabled = false;
  bool _biometricsEnabled = false;
  DateTime? _lastExportDate;
  final List<String> _recentSearches = [];

  @override
  Future<bool> isAppLockEnabled() async => _appLockEnabled;

  @override
  Future<void> setAppLockEnabled(bool enabled) async {
    _appLockEnabled = enabled;
  }

  @override
  Future<bool> isBiometricsEnabled() async => _biometricsEnabled;

  @override
  Future<void> setBiometricsEnabled(bool enabled) async {
    _biometricsEnabled = enabled;
  }

  @override
  Future<DateTime?> getLastExportDate() async => _lastExportDate;

  @override
  Future<void> setLastExportDate(DateTime date) async {
    _lastExportDate = date;
  }

  @override
  Future<List<String>> getRecentSearches() async =>
      List<String>.from(_recentSearches);

  @override
  Future<void> addRecentSearch(String query) async {
    _recentSearches.remove(query);
    _recentSearches.insert(0, query);
    if (_recentSearches.length > 5) {
      _recentSearches.removeRange(5, _recentSearches.length);
    }
  }

  @override
  Future<void> clearRecentSearches() async => _recentSearches.clear();
}
