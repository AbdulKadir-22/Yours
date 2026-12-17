import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._db);

  final AppDatabase _db;

  static const _lockEnabledKey = 'lock_enabled';
  static const _biometricsEnabledKey = 'biometrics_enabled';
  static const _lastExportKey = 'last_export_iso';
  static const _recentSearchesKey = 'recent_searches';

  Future<String?> _get(String key) async {
    final row = await (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _set(String key, String value) async {
    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(key: key, value: value),
        );
  }

  @override
  Future<bool> isAppLockEnabled() async => (await _get(_lockEnabledKey)) == 'true';

  @override
  Future<void> setAppLockEnabled(bool enabled) =>
      _set(_lockEnabledKey, enabled.toString());

  @override
  Future<bool> isBiometricsEnabled() async =>
      (await _get(_biometricsEnabledKey)) == 'true';

  @override
  Future<void> setBiometricsEnabled(bool enabled) =>
      _set(_biometricsEnabledKey, enabled.toString());

  @override
  Future<DateTime?> getLastExportDate() async {
    final raw = await _get(_lastExportKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<void> setLastExportDate(DateTime date) =>
      _set(_lastExportKey, date.toIso8601String());

  @override
  Future<List<String>> getRecentSearches() async {
    final raw = await _get(_recentSearchesKey);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.cast<String>();
  }

  @override
  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.from(await getRecentSearches())
      ..removeWhere((q) => q.toLowerCase() == trimmed.toLowerCase())
      ..insert(0, trimmed);
    if (current.length > 5) {
      current.removeRange(5, current.length);
    }
    await _set(_recentSearchesKey, jsonEncode(current));
  }

  @override
  Future<void> clearRecentSearches() => _set(_recentSearchesKey, '[]');
}

