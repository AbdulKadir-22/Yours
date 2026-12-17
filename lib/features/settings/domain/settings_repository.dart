/// Repository interface for app settings (e.g. App Lock, biometrics, backup, search).
abstract interface class SettingsRepository {
  Future<bool> isAppLockEnabled();
  Future<void> setAppLockEnabled(bool enabled);

  Future<bool> isBiometricsEnabled();
  Future<void> setBiometricsEnabled(bool enabled);

  Future<DateTime?> getLastExportDate();
  Future<void> setLastExportDate(DateTime date);

  Future<List<String>> getRecentSearches();
  Future<void> addRecentSearch(String query);
  Future<void> clearRecentSearches();
}
