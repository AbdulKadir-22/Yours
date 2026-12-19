import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/security/backup_crypto.dart';
import '../domain/backup_repository.dart';

/// Device-local security preference keys that should not be overwritten on import.
const Set<String> _preservedLocalSettingKeys = {
  'lock_enabled',
  'biometrics_enabled',
};

class _EncodeZipInput {
  const _EncodeZipInput({
    required this.jsonBytes,
    required this.imageFiles,
  });

  final Uint8List jsonBytes;
  final Map<String, Uint8List> imageFiles;
}

class _DecodeArchiveInput {
  const _DecodeArchiveInput({
    required this.zipBytes,
    required this.includeImages,
  });

  final Uint8List zipBytes;
  final bool includeImages;
}

class _DecodedBackupArchive {
  const _DecodedBackupArchive({
    required this.jsonMap,
    required this.imageFiles,
  });

  final Map<String, dynamic> jsonMap;
  final Map<String, Uint8List> imageFiles;
}

String _normalizeArchivePath(String rawPath) {
  return rawPath.replaceAll('\\', '/');
}

bool _isSafeArchivePath(String archivePath) {
  final normalized = _normalizeArchivePath(archivePath);
  if (normalized.isEmpty ||
      normalized.startsWith('/') ||
      normalized.contains('\u0000')) {
    return false;
  }
  final segments = normalized.split('/');
  if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
    return false;
  }
  // Reject Windows drive letters like "C:foo".
  if (segments.first.contains(':')) {
    return false;
  }
  return true;
}

Uint8List _encodeBackupZip(_EncodeZipInput input) {
  final archive = Archive();
  archive.addFile(
    ArchiveFile('data.json', input.jsonBytes.length, input.jsonBytes),
  );
  for (final entry in input.imageFiles.entries) {
    final name = _normalizeArchivePath(entry.key);
    archive.addFile(
      ArchiveFile(name, entry.value.length, entry.value),
    );
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

_DecodedBackupArchive _decodeBackupArchive(_DecodeArchiveInput input) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(input.zipBytes);
  } catch (e) {
    throw FormatException('Invalid or corrupted backup archive: $e');
  }

  final dataFile = archive.findFile('data.json');
  if (dataFile == null) {
    throw const FormatException('Invalid backup: missing data.json.');
  }

  final Map<String, dynamic> jsonMap;
  try {
    final content = utf8.decode(dataFile.content as List<int>);
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup: data.json must be an object.');
    }
    jsonMap = decoded;
  } on FormatException {
    rethrow;
  } catch (e) {
    throw FormatException('Invalid backup: could not read data.json ($e).');
  }

  final files = <String, Uint8List>{};
  if (input.includeImages) {
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final normalized = _normalizeArchivePath(file.name);
      if (normalized == 'data.json') continue;
      if (!_isSafeArchivePath(normalized)) {
        throw FormatException(
          'Invalid backup: unsafe file path "$normalized".',
        );
      }
      files[normalized] = Uint8List.fromList(file.content as List<int>);
    }
  }

  return _DecodedBackupArchive(jsonMap: jsonMap, imageFiles: files);
}

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(
    this._db, {
    Uuid? uuid,
    Future<Directory> Function()? documentsDirectoryProvider,
  })  : _uuid = uuid ?? const Uuid(),
        _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final db.AppDatabase _db;
  final Uuid _uuid;
  final Future<Directory> Function() _documentsDirectoryProvider;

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

  Future<void> _addFileIfInsideDocs(
    Map<String, Uint8List> target,
    Directory docs,
    String? storedPath,
  ) async {
    if (storedPath == null || storedPath.isEmpty) return;

    final String relPath;
    final File file;
    if (p.isAbsolute(storedPath)) {
      if (!p.isWithin(docs.path, storedPath)) return;
      relPath = _normalizeArchivePath(p.relative(storedPath, from: docs.path));
      file = File(storedPath);
    } else {
      relPath = _normalizeArchivePath(storedPath);
      file = File(p.join(docs.path, storedPath));
    }

    if (!_isSafeArchivePath(relPath) || target.containsKey(relPath)) return;
    if (await file.exists()) {
      target[relPath] = await file.readAsBytes();
    }
  }

  /// Packages a character photo or profile avatar into [target] and returns
  /// the portable relative archive path to write into `data.json`.
  /// Handles both paths inside [docs] and external absolute paths (e.g.
  /// `image_picker` cache files) by copying them under [fallbackArchivePrefix].
  Future<String?> _packageAvatarFile(
    Map<String, Uint8List> target,
    Directory docs,
    String? storedPath,
    String fallbackArchivePrefix,
  ) async {
    if (storedPath == null || storedPath.isEmpty) return storedPath;

    final String relPath;
    final File file;
    if (p.isAbsolute(storedPath)) {
      file = File(storedPath);
      if (p.isWithin(docs.path, storedPath)) {
        relPath = _normalizeArchivePath(p.relative(storedPath, from: docs.path));
      } else {
        if (!await file.exists()) return storedPath;
        final rawExt = p.extension(storedPath);
        final ext = rawExt.isNotEmpty && rawExt.length <= 10 ? rawExt : '.jpg';
        relPath = _normalizeArchivePath('$fallbackArchivePrefix$ext');
      }
    } else {
      relPath = _normalizeArchivePath(storedPath);
      file = File(p.join(docs.path, storedPath));
    }

    if (!_isSafeArchivePath(relPath)) return storedPath;
    if (!target.containsKey(relPath) && await file.exists()) {
      target[relPath] = await file.readAsBytes();
    }
    return target.containsKey(relPath) ? relPath : storedPath;
  }

  @override
  Future<Uint8List> exportArchive({String? passphrase}) async {
    final entries = await _db.select(_db.entries).get();
    final characters = await _db.select(_db.characters).get();
    final links = await _db.select(_db.entryCharacters).get();
    final images = await _db.select(_db.images).get();
    final settings = await _db.select(_db.appSettings).get();
    final tasks = await _db.select(_db.tasks).get();
    final subtasks = await _db.select(_db.subtasks).get();
    final taskCharacters = await _db.select(_db.taskCharacters).get();

    final docs = await _documentsDirectoryProvider();
    final imageFiles = <String, Uint8List>{};

    for (final img in images) {
      await _addFileIfInsideDocs(imageFiles, docs, img.path);
      final thumbRel = p.join('images', 'thumbs', p.basename(img.path));
      await _addFileIfInsideDocs(imageFiles, docs, thumbRel);
    }

    final exportedSettings = <Map<String, String>>[];
    for (final s in settings) {
      if (s.key == 'profile_avatar_path') {
        final archivedPath = await _packageAvatarFile(
          imageFiles,
          docs,
          s.value,
          'avatars/profile/owner',
        );
        exportedSettings.add({'key': s.key, 'value': archivedPath ?? s.value});
      } else {
        exportedSettings.add({'key': s.key, 'value': s.value});
      }
    }

    final exportedCharacters = <Map<String, dynamic>>[];
    for (final c in characters) {
      final archivedPhoto = await _packageAvatarFile(
        imageFiles,
        docs,
        c.photoPath,
        'avatars/characters/${c.id}',
      );
      exportedCharacters.add({
        'id': c.id,
        'name': c.name,
        'relation': c.relation,
        'photoPath': archivedPhoto,
        'birthday': c.birthday?.toIso8601String(),
        'metOn': c.metOn?.toIso8601String(),
        'notes': c.notes,
        'createdAt': c.createdAt.toIso8601String(),
      });
    }

    final payload = {
      'schemaVersion': _db.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': exportedSettings,
      'characters': exportedCharacters,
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
      'tasks': [
        for (final t in tasks)
          {
            'id': t.id,
            'title': t.title,
            'notes': t.notes,
            'priority': t.priority,
            'deadlineAt': t.deadlineAt,
            'deadlineHasTime': t.deadlineHasTime,
            'completedAt': t.completedAt,
            'createdAt': t.createdAt,
            'repeatType': t.repeatType,
            'repeatWeekdays': t.repeatWeekdays,
            'repeatInterval': t.repeatInterval,
            'reminderOffsetMin': t.reminderOffsetMin,
            'linkedEntryId': t.linkedEntryId,
            'sortOrder': t.sortOrder,
          },
      ],
      'subtasks': [
        for (final st in subtasks)
          {
            'id': st.id,
            'taskId': st.taskId,
            'title': st.title,
            'isDone': st.isDone,
            'sortOrder': st.sortOrder,
          },
      ],
      'taskCharacters': [
        for (final tc in taskCharacters)
          {'taskId': tc.taskId, 'characterId': tc.characterId},
      ],
    };

    final jsonBytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
    final zipBytes = await compute(
      _encodeBackupZip,
      _EncodeZipInput(jsonBytes: jsonBytes, imageFiles: imageFiles),
    );

    if (passphrase != null && passphrase.isNotEmpty) {
      return BackupCrypto.encrypt(zipBytes, passphrase);
    }
    return zipBytes;
  }

  void _validatePayload(Map<String, dynamic> jsonMap) {
    final schemaVersion = jsonMap['schemaVersion'];
    if (schemaVersion is! int ||
        schemaVersion < 1 ||
        schemaVersion > _db.schemaVersion) {
      throw FormatException(
        'Unsupported backup schema version: $schemaVersion',
      );
    }

    for (final requiredList in const [
      'characters',
      'entries',
      'entryCharacters',
      'images',
    ]) {
      if (jsonMap[requiredList] is! List) {
        throw FormatException(
          'Invalid backup: missing or malformed "$requiredList" section.',
        );
      }
    }

    for (final optionalList in const [
      'settings',
      'tasks',
      'subtasks',
      'taskCharacters',
    ]) {
      final value = jsonMap[optionalList];
      if (value != null && value is! List) {
        throw FormatException(
          'Invalid backup: malformed "$optionalList" section.',
        );
      }
    }
  }

  Future<_DecodedBackupArchive> _decodeAndValidate(
    Uint8List bytes, {
    String? passphrase,
    required bool includeImages,
  }) async {
    var zipBytes = bytes;
    if (BackupCrypto.isEncryptedBackup(bytes)) {
      if (passphrase == null || passphrase.isEmpty) {
        throw const FormatException('Passphrase required for encrypted backup.');
      }
      zipBytes = await BackupCrypto.decrypt(bytes, passphrase);
    }

    final decoded = await compute(
      _decodeBackupArchive,
      _DecodeArchiveInput(zipBytes: zipBytes, includeImages: includeImages),
    );

    _validatePayload(decoded.jsonMap);
    return decoded;
  }

  @override
  Future<BackupSummary> inspectArchive(
    Uint8List bytes, {
    String? passphrase,
  }) async {
    final decoded = await _decodeAndValidate(
      bytes,
      passphrase: passphrase,
      includeImages: false,
    );
    final jsonMap = decoded.jsonMap;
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
    final decoded = await _decodeAndValidate(
      bytes,
      passphrase: passphrase,
      includeImages: true,
    );
    final jsonMap = decoded.jsonMap;
    final imageBytesMap = decoded.imageFiles;

    final hasTasksSection = jsonMap['tasks'] is List;
    final settingsList = (jsonMap['settings'] as List<dynamic>?) ?? const [];
    final charactersList = jsonMap['characters'] as List<dynamic>;
    final entriesList = jsonMap['entries'] as List<dynamic>;
    final entryCharLinks = jsonMap['entryCharacters'] as List<dynamic>;
    final imagesList = jsonMap['images'] as List<dynamic>;
    final tasksList = (jsonMap['tasks'] as List<dynamic>?) ?? const [];
    final subtasksList = (jsonMap['subtasks'] as List<dynamic>?) ?? const [];
    final taskCharLinks =
        (jsonMap['taskCharacters'] as List<dynamic>?) ?? const [];

    final docs = await _documentsDirectoryProvider();
    final tempDir = Directory(p.join(docs.path, 'import_tmp_${_uuid.v4()}'));
    await tempDir.create(recursive: true);

    try {
      // Extract files to temp directory first so DB stays untouched on I/O failure.
      final extractedFiles = <String, File>{};
      for (final entry in imageBytesMap.entries) {
        final target = File(p.joinAll([tempDir.path, ...entry.key.split('/')]));
        await target.parent.create(recursive: true);
        await target.writeAsBytes(entry.value);
        extractedFiles[entry.key] = target;
      }

      // Resolves relative archive paths back to absolute local paths for AvatarImage.
      String? resolveRestoredAvatarPath(String? storedPath) {
        if (storedPath == null || storedPath.isEmpty) return storedPath;
        final normalized = _normalizeArchivePath(storedPath);
        if (!p.isAbsolute(storedPath) &&
            _isSafeArchivePath(normalized) &&
            extractedFiles.containsKey(normalized)) {
          return p.joinAll([docs.path, ...normalized.split('/')]);
        }
        return storedPath;
      }

      await _db.transaction(() async {
        if (mode == BackupImportMode.replace) {
          if (hasTasksSection) {
            await _db.delete(_db.subtasks).go();
            await _db.delete(_db.taskCharacters).go();
            await _db.delete(_db.tasks).go();
          }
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
        final existingTaskIds = {
          for (final t in await _db.select(_db.tasks).get()) t.id,
        };
        final existingSubtaskIds = {
          for (final st in await _db.select(_db.subtasks).get()) st.id,
        };

        final charIdMap = <String, String>{};
        for (final raw in charactersList) {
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
                  photoPath: Value(
                    resolveRestoredAvatarPath(c['photoPath'] as String?),
                  ),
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
        for (final raw in entriesList) {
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

        for (final raw in entryCharLinks) {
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

        for (final raw in imagesList) {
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

        final taskIdMap = <String, String>{};
        for (final raw in tasksList) {
          final t = raw as Map<String, dynamic>;
          final oldId = t['id'] as String;
          final newId = (mode == BackupImportMode.merge &&
                  existingTaskIds.contains(oldId))
              ? _uuid.v4()
              : oldId;
          taskIdMap[oldId] = newId;

          final oldLinkedEntryId = t['linkedEntryId'] as String?;
          final mappedLinkedEntryId = oldLinkedEntryId != null
              ? entryIdMap[oldLinkedEntryId]
              : null;

          await _db.into(_db.tasks).insertOnConflictUpdate(
                db.TasksCompanion.insert(
                  id: newId,
                  title: t['title'] as String,
                  notes: Value((t['notes'] as String?) ?? ''),
                  priority: Value((t['priority'] as int?) ?? 1),
                  deadlineAt: Value(t['deadlineAt'] as int?),
                  deadlineHasTime:
                      Value((t['deadlineHasTime'] as bool?) ?? false),
                  completedAt: Value(t['completedAt'] as int?),
                  createdAt: t['createdAt'] as int,
                  repeatType: Value((t['repeatType'] as String?) ?? 'none'),
                  repeatWeekdays: Value((t['repeatWeekdays'] as int?) ?? 0),
                  repeatInterval: Value((t['repeatInterval'] as int?) ?? 1),
                  reminderOffsetMin: Value(t['reminderOffsetMin'] as int?),
                  linkedEntryId: Value(mappedLinkedEntryId),
                  sortOrder: Value((t['sortOrder'] as int?) ?? 0),
                ),
              );
        }

        for (final raw in subtasksList) {
          final st = raw as Map<String, dynamic>;
          final mappedTaskId = taskIdMap[st['taskId'] as String];
          if (mappedTaskId == null) continue;
          final oldId = st['id'] as String;
          final newId = (mode == BackupImportMode.merge &&
                  existingSubtaskIds.contains(oldId))
              ? _uuid.v4()
              : oldId;

          await _db.into(_db.subtasks).insertOnConflictUpdate(
                db.SubtasksCompanion.insert(
                  id: newId,
                  taskId: mappedTaskId,
                  title: st['title'] as String,
                  isDone: Value((st['isDone'] as bool?) ?? false),
                  sortOrder: Value((st['sortOrder'] as int?) ?? 0),
                ),
              );
        }

        for (final raw in taskCharLinks) {
          final tc = raw as Map<String, dynamic>;
          final mappedTaskId = taskIdMap[tc['taskId'] as String];
          final mappedCharId = charIdMap[tc['characterId'] as String];
          if (mappedTaskId != null && mappedCharId != null) {
            await _db.into(_db.taskCharacters).insert(
                  db.TaskCharactersCompanion.insert(
                    taskId: mappedTaskId,
                    characterId: mappedCharId,
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
        }

        if (mode == BackupImportMode.replace) {
          for (final raw in settingsList) {
            final s = raw as Map<String, dynamic>;
            final key = s['key'] as String?;
            final value = s['value'] as String?;
            if (key == null || value == null) continue;
            if (_preservedLocalSettingKeys.contains(key)) continue;
            final resolvedValue = key == 'profile_avatar_path'
                ? (resolveRestoredAvatarPath(value) ?? value)
                : value;
            await _db.into(_db.appSettings).insertOnConflictUpdate(
                  db.AppSettingsCompanion.insert(
                    key: key,
                    value: resolvedValue,
                  ),
                );
          }
        } else {
          // In merge mode, only backfill missing non-security settings.
          final existingSettingKeys = {
            for (final s in await _db.select(_db.appSettings).get()) s.key,
          };
          for (final raw in settingsList) {
            final s = raw as Map<String, dynamic>;
            final key = s['key'] as String?;
            final value = s['value'] as String?;
            if (key == null || value == null) continue;
            if (_preservedLocalSettingKeys.contains(key)) continue;
            if (existingSettingKeys.contains(key)) continue;
            final resolvedValue = key == 'profile_avatar_path'
                ? (resolveRestoredAvatarPath(value) ?? value)
                : value;
            await _db.into(_db.appSettings).insertOnConflictUpdate(
                  db.AppSettingsCompanion.insert(
                    key: key,
                    value: resolvedValue,
                  ),
                );
          }
        }
      });

      // Copy extracted files into appDocuments only after DB transaction succeeds.
      for (final entry in extractedFiles.entries) {
        final dest = File(p.joinAll([docs.path, ...entry.key.split('/')]));
        await dest.parent.create(recursive: true);
        await entry.value.copy(dest.path);
      }

      // Ensure gallery thumbnails exist for older backups that omitted thumbs/.
      for (final raw in imagesList) {
        final i = raw as Map<String, dynamic>;
        final imgPath = i['path'] as String?;
        if (imgPath == null || imgPath.isEmpty) continue;
        final normalized = _normalizeArchivePath(imgPath);
        final fullFile = File(p.joinAll([docs.path, ...normalized.split('/')]));
        if (!await fullFile.exists()) continue;
        final thumbFile = File(
          p.join(docs.path, 'images', 'thumbs', p.basename(normalized)),
        );
        if (!await thumbFile.exists()) {
          await thumbFile.parent.create(recursive: true);
          await fullFile.copy(thumbFile.path);
        }
      }
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  }
}
