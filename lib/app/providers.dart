import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/storage/image_storage_service.dart';
import '../features/backup/data/backup_repository_impl.dart';
import '../features/backup/domain/backup_repository.dart';
import '../features/characters/data/character_repository_impl.dart';
import '../features/characters/domain/characters_repository.dart';
import '../features/entries/data/entry_repository_impl.dart';
import '../features/entries/data/webp_image_processor.dart';
import '../features/entries/domain/entries_repository.dart';
import '../features/entries/domain/image_processor.dart';
import '../features/gallery/data/image_repository_impl.dart';
import '../features/gallery/domain/image_repository.dart';
import '../features/profile/data/profile_repository_impl.dart';
import '../features/profile/domain/profile_repository.dart';
import '../features/search/data/search_repository_impl.dart';
import '../features/search/domain/search_repository.dart';
import '../features/settings/data/settings_repository_impl.dart';
import '../features/settings/domain/settings_repository.dart';

/// Overridden in `main.dart` with the opened SQLCipher [AppDatabase].
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('appDatabaseProvider must be overridden in main.dart');
});

/// Overridden in `main.dart` with the initial app-lock state from DB.
final initialLockEnabledProvider = Provider<bool>((ref) => false);

final imageStorageServiceProvider = Provider<ImageStorageService>((ref) {
  return LocalImageStorageService();
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(ref.watch(appDatabaseProvider));
});

final entriesRepositoryProvider = Provider<EntriesRepository>((ref) {
  return EntryRepositoryImpl(
    ref.watch(appDatabaseProvider),
    ref.watch(imageStorageServiceProvider),
  );
});

final imageProcessorProvider = Provider<ImageProcessor>((ref) {
  return WebPImageProcessor(ref.watch(imageStorageServiceProvider));
});

final charactersRepositoryProvider = Provider<CharactersRepository>((ref) {
  return CharacterRepositoryImpl(ref.watch(appDatabaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(appDatabaseProvider));
});

final imageRepositoryProvider = Provider<ImageRepository>((ref) {
  return ImageRepositoryImpl(
    ref.watch(appDatabaseProvider),
    ref.watch(imageStorageServiceProvider),
  );
});

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepositoryImpl(ref.watch(appDatabaseProvider));
});

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepositoryImpl(ref.watch(appDatabaseProvider));
});
