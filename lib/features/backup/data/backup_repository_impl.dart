import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/security/backup_crypto.dart';
import '../domain/backup_repository.dart';

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final db.AppDatabase _db;
  final Uuid _uuid;

  @override
  Future<BackupStats> getStats() async {
    final entries = await _db.select(_db.entries).get();
    final characters = await _db.select(_db.characters).get();
    final images = await _db.select(_db.images).get();
    final totalBytes = images.fold<int>(0, (sum, i) => sum + i.sizeBytes);
    return BackupStats(
      entryCount: entries.length,
      characterCount: characters.length,
      imageCount: images.length,
      totalImageBytes: totalBytes,
    );
  }

  @override
  Future<Uint8List> exportArchive({String? passphrase}) async {
    final entries = await _db.select(_db.entries).get();
    final characters = await _db.select(_db.characters).get();
    final links = await _db.select(_db.entryCharacters).get();
    final images = await _db.select(_db.images).get();
    final settings = await _db.select(_db.appSettings).get();

    final docs = await getApplicationDocumentsDirectory();
    final imageFiles = <String, Uint8List>{};
    for (final img in images) {
      final file = File(p.join(docs.path, img.path));
      if (await file.exists()) {
        imageFiles[img.path] = await file.readAsBytes();
      }
    }

    final payload = {
      'schemaVersion': _db.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': [
        for (final s in settings) {'key': s.key, 'value': s.value},
      ],
      'characters': [
        for (final c in characters)
          {
            'id': c.id,
            'name': c.name,
            'relation': c.relation,
            'photoPath': c.photoPath,
            'birthday': c.birthday?.toIso8601String(),
            'metOn': c.metOn?.toIso8601String(),
            'notes': c.notes,
            'createdAt': c.createdAt.toIso8601String(),
          },
      ],
      'entries': [
        for (final e in entries)
          {
            'id': e.id,
            'date': e.date.toIso8601String(),
            'title': e.title,
            'body': e.body,
            'createdAt': e.createdAt.toIso8601String(),
            'updatedAt': e.updatedAt.toIso8601String(),
          },
      ],
      'entryCharacters': [
        for (final l in links)
          {'entryId': l.entryId, 'characterId': l.characterId},
      ],
      'images': [
        for (final i in images)
          {
            'id': i.id,
            'entryId': i.entryId,
            'path': i.path,
            'width': i.width,
            'height': i.height,
            'sizeBytes': i.sizeBytes,
            'createdAt': i.createdAt.toIso8601String(),
          },
      ],
    };

    final jsonBytes = utf8.encode(jsonEncode(payload));
    final zipBytes = await Isolate.run(() {
      final archive = Archive();
      archive.addFile(ArchiveFile('data.json', jsonBytes.length, jsonBytes));
      for (final entry in imageFiles.entries) {
        archive.addFile(
          ArchiveFile(entry.key, entry.value.length, entry.value),
        );
      }
      return Uint8List.fromList(ZipEncoder().encode(archive));
    });

    if (passphrase != null && passphrase.isNotEmpty) {
      return BackupCrypto.encrypt(zipBytes, passphrase);
    }
    return zipBytes;
  }

  Future<Map<String, dynamic>> _decodeAndValidate(
    Uint8List bytes, {
    String? passphrase,
  }) async {
    var zipBytes = bytes;
    if (BackupCrypto.isEncryptedBackup(bytes)) {
      if (passphrase == null || passphrase.isEmpty) {
        throw const FormatException('Passphrase required for encrypted backup.');
      }
      zipBytes = await BackupCrypto.decrypt(bytes, passphrase);
    }

    final jsonMap = await Isolate.run(() {
      final archive = ZipDecoder().decodeBytes(zipBytes);
      final dataFile = archive.findFile('data.json');
      if (dataFile == null) {
        throw const FormatException('Invalid backup: missing data.json.');
      }
      final content = utf8.decode(dataFile.content as List<int>);
      return jsonDecode(content) as Map<String, dynamic>;
    });

    final schemaVersion = jsonMap['schemaVersion'] as int?;
    if (schemaVersion == null || schemaVersion > _db.schemaVersion) {
      throw FormatException(
        'Unsupported backup schema version: $schemaVersion',
      );
    }
    return jsonMap;
  }

  @override
  Future<BackupSummary> inspectArchive(
    Uint8List bytes, {
    String? passphrase,
  }) async {
    final jsonMap = await _decodeAndValidate(bytes, passphrase: passphrase);
    return BackupSummary(
      schemaVersion: jsonMap['schemaVersion'] as int,
      entryCount: (jsonMap['entries'] as List<dynamic>).length,
      characterCount: (jsonMap['characters'] as List<dynamic>).length,
      imageCount: (jsonMap['images'] as List<dynamic>).length,
    );
  }

  @override
  Future<void> importArchive(
    Uint8List bytes, {
    required BackupImportMode mode,
    String? passphrase,
  }) async {
    var zipBytes = bytes;
    if (BackupCrypto.isEncryptedBackup(bytes)) {
      if (passphrase == null || passphrase.isEmpty) {
        throw const FormatException('Passphrase required for encrypted backup.');
      }
      zipBytes = await BackupCrypto.decrypt(bytes, passphrase);
    }

    final jsonMap = await _decodeAndValidate(zipBytes);
    final imageBytesMap = await Isolate.run(() {
      final archive = ZipDecoder().decodeBytes(zipBytes);
      final files = <String, Uint8List>{};
      for (final file in archive.files) {
        if (file.isFile && file.name != 'data.json') {
          files[file.name] = Uint8List.fromList(file.content as List<int>);
        }
      }
      return files;
    });

    final docs = await getApplicationDocumentsDirectory();
    final tempDir = Directory(p.join(docs.path, 'import_tmp_${_uuid.v4()}'));
    await tempDir.create(recursive: true);

    try {
      // Extract images to temp directory first.
      final extractedImages = <String, File>{};
      for (final entry in imageBytesMap.entries) {
        final target = File(p.join(tempDir.path, entry.key));
        await target.parent.create(recursive: true);
        await target.writeAsBytes(entry.value);
        extractedImages[entry.key] = target;
      }

      await _db.transaction(() async {
        if (mode == BackupImportMode.replace) {
          await _db.delete(_db.entryCharacters).go();
          await _db.delete(_db.images).go();
          await _db.delete(_db.entries).go();
          await _db.delete(_db.characters).go();
        }

        final existingEntries = await _db.select(_db.entries).get();
        final existingHashes = {
          for (final e in existingEntries)
            BackupCrypto.sha256Hex(
              '${e.date.toIso8601String()}|${e.title}|${e.body}',
            ),
        };
        final existingEntryIds = {for (final e in existingEntries) e.id};
        final existingCharIds = {
          for (final c in await _db.select(_db.characters).get()) c.id,
        };

        final charIdMap = <String, String>{};
        for (final raw in (jsonMap['characters'] as List<dynamic>)) {
          final c = raw as Map<String, dynamic>;
          final oldId = c['id'] as String;
          final newId = (mode == BackupImportMode.merge &&
                  existingCharIds.contains(oldId))
              ? _uuid.v4()
              : oldId;
          charIdMap[oldId] = newId;

          await _db.into(_db.characters).insertOnConflictUpdate(
                db.CharactersCompanion.insert(
                  id: newId,
                  name: c['name'] as String,
                  relation: c['relation'] as String,
                  photoPath: Value(c['photoPath'] as String?),
                  birthday: Value(
                    c['birthday'] != null
                        ? DateTime.parse(c['birthday'] as String)
                        : null,
                  ),
                  metOn: Value(
                    c['metOn'] != null
                        ? DateTime.parse(c['metOn'] as String)
                        : null,
                  ),
                  notes: Value((c['notes'] as String?) ?? ''),
                  createdAt: DateTime.parse(c['createdAt'] as String),
                ),
              );
        }

        final entryIdMap = <String, String>{};
        for (final raw in (jsonMap['entries'] as List<dynamic>)) {
          final e = raw as Map<String, dynamic>;
          final date = DateTime.parse(e['date'] as String);
          final title = e['title'] as String;
          final body = e['body'] as String;
          final hash = BackupCrypto.sha256Hex(
            '${date.toIso8601String()}|$title|$body',
          );

          if (mode == BackupImportMode.merge && existingHashes.contains(hash)) {
            continue;
          }

          final oldId = e['id'] as String;
          final newId = (mode == BackupImportMode.merge &&
                  existingEntryIds.contains(oldId))
              ? _uuid.v4()
              : oldId;
          entryIdMap[oldId] = newId;

          await _db.into(_db.entries).insertOnConflictUpdate(
                db.EntriesCompanion.insert(
                  id: newId,
                  date: date,
                  title: title,
                  body: body,
                  createdAt: DateTime.parse(e['createdAt'] as String),
                  updatedAt: DateTime.parse(e['updatedAt'] as String),
                ),
              );
        }

        for (final raw in (jsonMap['entryCharacters'] as List<dynamic>)) {
          final l = raw as Map<String, dynamic>;
          final mappedEntry = entryIdMap[l['entryId'] as String];
          final mappedChar = charIdMap[l['characterId'] as String];
          if (mappedEntry != null && mappedChar != null) {
            await _db.into(_db.entryCharacters).insert(
                  db.EntryCharactersCompanion.insert(
                    entryId: mappedEntry,
                    characterId: mappedChar,
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
        }

        for (final raw in (jsonMap['images'] as List<dynamic>)) {
          final i = raw as Map<String, dynamic>;
          final oldEntryId = i['entryId'] as String?;
          final mappedEntryId =
              oldEntryId != null ? entryIdMap[oldEntryId] : null;
          if (oldEntryId != null && mappedEntryId == null) continue;

          await _db.into(_db.images).insertOnConflictUpdate(
                db.ImagesCompanion.insert(
                  id: mode == BackupImportMode.merge
                      ? _uuid.v4()
                      : i['id'] as String,
                  entryId: Value(mappedEntryId),
                  path: i['path'] as String,
                  width: Value((i['width'] as int?) ?? 0),
                  height: Value((i['height'] as int?) ?? 0),
                  sizeBytes: Value((i['sizeBytes'] as int?) ?? 0),
                  createdAt: DateTime.parse(i['createdAt'] as String),
                ),
              );
        }
      });

      // Move extracted images into appDocuments only after DB transaction succeeds.
      for (final entry in extractedImages.entries) {
        final dest = File(p.join(docs.path, entry.key));
        await dest.parent.create(recursive: true);
        await entry.value.copy(dest.path);
      }
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  }
}

