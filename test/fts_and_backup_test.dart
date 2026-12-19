import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:yours/core/database/app_database.dart' as db;
import 'package:yours/core/security/backup_crypto.dart';
import 'package:yours/features/backup/data/backup_repository_impl.dart';
import 'package:yours/features/backup/domain/backup_repository.dart';
import 'package:yours/features/search/data/search_repository_impl.dart';

void main() {
  group('sanitizeFtsQuery', () {
    test('strips special FTS5 characters and appends prefix wildcard', () {
      expect(sanitizeFtsQuery('kyoto'), 'kyoto*');
      expect(sanitizeFtsQuery('  "trip" (kyoto)* '), 'trip* kyoto*');
      expect(sanitizeFtsQuery('---***'), '');
    });
  });

  group('BackupCrypto', () {
    test('encrypts and decrypts bytes with magic header', () async {
      final plain = Uint8List.fromList(utf8.encode('{"entries":[]}'));
      final encrypted = await BackupCrypto.encrypt(plain, 'secret-passphrase');

      expect(BackupCrypto.isEncryptedBackup(encrypted), isTrue);
      final decrypted =
          await BackupCrypto.decrypt(encrypted, 'secret-passphrase');
      expect(utf8.decode(decrypted), '{"entries":[]}');
    });
  });

  group('BackupRepositoryImpl end-to-end', () {
    late Directory srcDir;
    late Directory srcCacheDir;
    late Directory dstDir;
    late db.AppDatabase srcDb;
    late db.AppDatabase dstDb;
    late BackupRepositoryImpl srcRepo;
    late BackupRepositoryImpl dstRepo;

    setUp(() async {
      srcDir = await Directory.systemTemp.createTemp('yours_backup_src_');
      srcCacheDir =
          await Directory.systemTemp.createTemp('yours_backup_cache_');
      dstDir = await Directory.systemTemp.createTemp('yours_backup_dst_');
      srcDb = db.AppDatabase.inMemory();
      dstDb = db.AppDatabase.inMemory();
      srcRepo = BackupRepositoryImpl(
        srcDb,
        documentsDirectoryProvider: () async => srcDir,
      );
      dstRepo = BackupRepositoryImpl(
        dstDb,
        documentsDirectoryProvider: () async => dstDir,
      );
    });

    tearDown(() async {
      await srcDb.close();
      await dstDb.close();
      if (await srcDir.exists()) await srcDir.delete(recursive: true);
      if (await srcCacheDir.exists()) await srcCacheDir.delete(recursive: true);
      if (await dstDir.exists()) await dstDir.delete(recursive: true);
    });

    Future<void> seedSourceData() async {
      final now = DateTime(2026, 12, 19, 10, 30);

      // Write image + thumbnail + external cache character photo & profile avatar
      final imgFile = File(p.join(srcDir.path, 'images', 'img1.webp'));
      await imgFile.parent.create(recursive: true);
      await imgFile.writeAsBytes([1, 2, 3, 4, 5]);

      final thumbFile =
          File(p.join(srcDir.path, 'images', 'thumbs', 'img1.webp'));
      await thumbFile.parent.create(recursive: true);
      await thumbFile.writeAsBytes([9, 8, 7]);

      final charPhotoFile = File(p.join(srcCacheDir.path, 'grace_photo.jpg'));
      await charPhotoFile.writeAsBytes([11, 22, 33]);

      final ownerAvatarFile = File(p.join(srcCacheDir.path, 'owner_avatar.png'));
      await ownerAvatarFile.writeAsBytes([44, 55, 66]);

      await srcDb.into(srcDb.characters).insert(
            db.CharactersCompanion.insert(
              id: 'c1',
              name: 'Grace',
              relation: 'Friend',
              photoPath: Value(charPhotoFile.path),
              createdAt: now,
            ),
          );
      await srcDb.into(srcDb.entries).insert(
            db.EntriesCompanion.insert(
              id: 'e1',
              date: now,
              title: 'Kyoto Morning',
              body: 'Walked through Arashiyama.',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await srcDb.into(srcDb.entryCharacters).insert(
            db.EntryCharactersCompanion.insert(
              entryId: 'e1',
              characterId: 'c1',
            ),
          );
      await srcDb.into(srcDb.images).insert(
            db.ImagesCompanion.insert(
              id: 'i1',
              entryId: const Value('e1'),
              path: 'images/img1.webp',
              width: const Value(800),
              height: const Value(600),
              sizeBytes: const Value(5),
              createdAt: now,
            ),
          );
      await srcDb.into(srcDb.tasks).insert(
            db.TasksCompanion.insert(
              id: 't1',
              title: 'Pack bags',
              notes: const Value('Don\'t forget adapter'),
              priority: const Value(2),
              createdAt: now.millisecondsSinceEpoch,
              linkedEntryId: const Value('e1'),
            ),
          );
      await srcDb.into(srcDb.subtasks).insert(
            db.SubtasksCompanion.insert(
              id: 's1',
              taskId: 't1',
              title: 'Passport',
              isDone: const Value(true),
              sortOrder: const Value(0),
            ),
          );
      await srcDb.into(srcDb.taskCharacters).insert(
            db.TaskCharactersCompanion.insert(
              taskId: 't1',
              characterId: 'c1',
            ),
          );
      await srcDb.into(srcDb.appSettings).insertOnConflictUpdate(
            db.AppSettingsCompanion.insert(
              key: 'profile_name',
              value: 'Ariont',
            ),
          );
      await srcDb.into(srcDb.appSettings).insertOnConflictUpdate(
            db.AppSettingsCompanion.insert(
              key: 'profile_avatar_path',
              value: ownerAvatarFile.path,
            ),
          );
      await srcDb.into(srcDb.appSettings).insertOnConflictUpdate(
            db.AppSettingsCompanion.insert(
              key: 'lock_enabled',
              value: 'true',
            ),
          );
    }

    test('exports, inspects, and imports unencrypted .zip with all data',
        () async {
      await seedSourceData();
      // Keep local lock_enabled false on destination to verify it is preserved.
      await dstDb.into(dstDb.appSettings).insertOnConflictUpdate(
            db.AppSettingsCompanion.insert(
              key: 'lock_enabled',
              value: 'false',
            ),
          );

      final zipBytes = await srcRepo.exportArchive();
      final summary = await dstRepo.inspectArchive(zipBytes);
      expect(summary.schemaVersion, 2);
      expect(summary.entryCount, 1);
      expect(summary.characterCount, 1);
      expect(summary.imageCount, 1);

      await dstRepo.importArchive(zipBytes, mode: BackupImportMode.replace);

      expect((await dstDb.select(dstDb.entries).get()).single.title,
          'Kyoto Morning');
      expect((await dstDb.select(dstDb.characters).get()).single.name, 'Grace');
      expect(await dstDb.select(dstDb.entryCharacters).get(), hasLength(1));
      expect(await dstDb.select(dstDb.images).get(), hasLength(1));
      expect((await dstDb.select(dstDb.tasks).get()).single.linkedEntryId, 'e1');
      expect((await dstDb.select(dstDb.subtasks).get()).single.title,
          'Passport');
      expect(await dstDb.select(dstDb.taskCharacters).get(), hasLength(1));

      final profileRow = await (dstDb.select(dstDb.appSettings)
            ..where((t) => t.key.equals('profile_name')))
          .getSingle();
      expect(profileRow.value, 'Ariont');

      final lockRow = await (dstDb.select(dstDb.appSettings)
            ..where((t) => t.key.equals('lock_enabled')))
          .getSingle();
      expect(lockRow.value, 'false');

      expect(
        await File(p.join(dstDir.path, 'images', 'img1.webp')).readAsBytes(),
        [1, 2, 3, 4, 5],
      );
      final restoredChar = (await dstDb.select(dstDb.characters).get()).single;
      expect(restoredChar.name, 'Grace');
      expect(restoredChar.photoPath,
          p.join(dstDir.path, 'avatars', 'characters', 'c1.jpg'));
      expect(await File(restoredChar.photoPath!).readAsBytes(), [11, 22, 33]);

      final avatarRow = await (dstDb.select(dstDb.appSettings)
            ..where((t) => t.key.equals('profile_avatar_path')))
          .getSingle();
      expect(avatarRow.value,
          p.join(dstDir.path, 'avatars', 'profile', 'owner.png'));
      expect(await File(avatarRow.value).readAsBytes(), [44, 55, 66]);

      expect(
        await File(p.join(dstDir.path, 'images', 'thumbs', 'img1.webp'))
            .readAsBytes(),
        [9, 8, 7],
      );
    });

    test('exports, inspects, and imports encrypted .jbk backup', () async {
      await seedSourceData();
      final encrypted = await srcRepo.exportArchive(passphrase: 'my-pass-123');
      expect(BackupCrypto.isEncryptedBackup(encrypted), isTrue);

      await expectLater(
        () => dstRepo.inspectArchive(encrypted, passphrase: 'wrong'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );

      final summary =
          await dstRepo.inspectArchive(encrypted, passphrase: 'my-pass-123');
      expect(summary.entryCount, 1);

      await dstRepo.importArchive(
        encrypted,
        mode: BackupImportMode.replace,
        passphrase: 'my-pass-123',
      );
      expect(await dstDb.select(dstDb.entries).get(), hasLength(1));
    });

    test('rejects invalid zip and path traversal without touching existing data',
        () async {
      final now = DateTime(2026, 12, 19);
      await dstDb.into(dstDb.entries).insert(
            db.EntriesCompanion.insert(
              id: 'keep-me',
              date: now,
              title: 'Existing',
              body: 'Safe',
              createdAt: now,
              updatedAt: now,
            ),
          );

      // Corrupted bytes
      await expectLater(
        () => dstRepo.importArchive(
          Uint8List.fromList([1, 2, 3, 4]),
          mode: BackupImportMode.replace,
        ),
        throwsA(isA<FormatException>()),
      );

      // Zip with unsafe path traversal entry
      final archive = Archive();
      final dataJson = utf8.encode(jsonEncode({
        'schemaVersion': 2,
        'characters': [],
        'entries': [],
        'entryCharacters': [],
        'images': [],
      }));
      archive.addFile(ArchiveFile('data.json', dataJson.length, dataJson));
      archive.addFile(ArchiveFile('../evil.txt', 3, [1, 2, 3]));
      final badZip = Uint8List.fromList(ZipEncoder().encode(archive));

      await expectLater(
        () => dstRepo.importArchive(badZip, mode: BackupImportMode.replace),
        throwsA(isA<FormatException>()),
      );

      // Existing data must remain intact
      final entries = await dstDb.select(dstDb.entries).get();
      expect(entries, hasLength(1));
      expect(entries.single.id, 'keep-me');
    });

    test('imports legacy v1 backup without tasks section cleanly', () async {
      final now = DateTime(2026, 12, 10);
      final payload = {
        'schemaVersion': 1,
        'characters': [],
        'entries': [
          {
            'id': 'old-e1',
            'date': now.toIso8601String(),
            'title': 'Legacy Note',
            'body': 'From v1',
            'createdAt': now.toIso8601String(),
            'updatedAt': now.toIso8601String(),
          },
        ],
        'entryCharacters': [],
        'images': [],
      };
      final archive = Archive();
      final dataJson = utf8.encode(jsonEncode(payload));
      archive.addFile(ArchiveFile('data.json', dataJson.length, dataJson));
      final v1Zip = Uint8List.fromList(ZipEncoder().encode(archive));

      await dstRepo.importArchive(v1Zip, mode: BackupImportMode.merge);
      final entries = await dstDb.select(dstDb.entries).get();
      expect(entries, hasLength(1));
      expect(entries.single.title, 'Legacy Note');
    });

    test('merge mode skips duplicate entries and keeps existing data', () async {
      await seedSourceData();
      final zipBytes = await srcRepo.exportArchive();

      await dstRepo.importArchive(zipBytes, mode: BackupImportMode.replace);
      await dstRepo.importArchive(zipBytes, mode: BackupImportMode.merge);

      expect(await dstDb.select(dstDb.entries).get(), hasLength(1));
    });
  });
}
