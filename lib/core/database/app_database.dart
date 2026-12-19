import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

part 'app_database.g.dart';

class Entries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Characters extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get relation => text()();
  TextColumn get photoPath => text().nullable()();
  DateTimeColumn get birthday => dateTime().nullable()();
  DateTimeColumn get metOn => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class EntryCharacters extends Table {
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  TextColumn get characterId =>
      text().references(Characters, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {entryId, characterId};
}

class Images extends Table {
  TextColumn get id => text()();
  TextColumn get entryId =>
      text().nullable().references(Entries, #id, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  IntColumn get width => integer().withDefault(const Constant(0))();
  IntColumn get height => integer().withDefault(const Constant(0))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get priority => integer().withDefault(const Constant(1))();
  IntColumn get deadlineAt => integer().nullable()();
  BoolColumn get deadlineHasTime =>
      boolean().withDefault(const Constant(false))();
  IntColumn get completedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  TextColumn get repeatType =>
      text().withDefault(const Constant('none'))();
  IntColumn get repeatWeekdays => integer().withDefault(const Constant(0))();
  IntColumn get repeatInterval => integer().withDefault(const Constant(1))();
  IntColumn get reminderOffsetMin => integer().nullable()();
  TextColumn get linkedEntryId =>
      text().nullable().references(Entries, #id, onDelete: KeyAction.setNull)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Subtasks extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class TaskCharacters extends Table {
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get characterId =>
      text().references(Characters, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {taskId, characterId};
}

@DriftDatabase(
  tables: [
    Entries,
    Characters,
    EntryCharacters,
    Images,
    AppSettings,
    Tasks,
    Subtasks,
    TaskCharacters,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Deletes the local database file (and any WAL/SHM sidecar files).
  static Future<void> deleteDatabaseFile() async {
    final dir = await getApplicationDocumentsDirectory();
    for (final suffix in ['', '-wal', '-shm']) {
      final file = File(p.join(dir.path, 'journal.db$suffix'));
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  /// Opens the SQLCipher-encrypted database at `<appDocuments>/journal.db`.
  static Future<AppDatabase> openEncrypted(String key) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'journal.db'));

    final executor = NativeDatabase.createInBackground(
      file,
      isolateSetup: () {
        open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
        open.overrideFor(
          OperatingSystem.linux,
          () => DynamicLibrary.open('libsqlite3.so.0'),
        );
      },
      setup: (rawDb) {
        final escaped = key.replaceAll("'", "''");
        rawDb.execute("PRAGMA key = '$escaped';");
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );
    return AppDatabase(executor);
  }

  /// Opens an in-memory database for unit/integration tests.
  factory AppDatabase.inMemory() {
    return AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createTaskIndexes();
          await _createFtsTablesAndTriggers();
          await _createTasksFtsAndTriggers();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(tasks);
            await m.createTable(subtasks);
            await m.createTable(taskCharacters);
            await _createTaskIndexes();
            await _createTasksFtsAndTriggers();
          }
        },
      );

  Future<void> _createTaskIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tasks_deadline_at ON tasks(deadline_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tasks_completed_at ON tasks(completed_at);',
    );
  }

  Future<void> _createTasksFtsAndTriggers() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS tasks_fts USING fts5(
        id UNINDEXED,
        title,
        notes,
        content='tasks',
        content_rowid='rowid'
      );
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS tasks_ai AFTER INSERT ON tasks BEGIN
        INSERT INTO tasks_fts(rowid, id, title, notes)
        VALUES (new.rowid, new.id, new.title, new.notes);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS tasks_ad AFTER DELETE ON tasks BEGIN
        INSERT INTO tasks_fts(tasks_fts, rowid, id, title, notes)
        VALUES ('delete', old.rowid, old.id, old.title, old.notes);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS tasks_au AFTER UPDATE ON tasks BEGIN
        INSERT INTO tasks_fts(tasks_fts, rowid, id, title, notes)
        VALUES ('delete', old.rowid, old.id, old.title, old.notes);
        INSERT INTO tasks_fts(rowid, id, title, notes)
        VALUES (new.rowid, new.id, new.title, new.notes);
      END;
    ''');
  }

  Future<void> _createFtsTablesAndTriggers() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS entries_fts USING fts5(
        id UNINDEXED,
        title,
        body,
        content='entries',
        content_rowid='rowid'
      );
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS entries_ai AFTER INSERT ON entries BEGIN
        INSERT INTO entries_fts(rowid, id, title, body)
        VALUES (new.rowid, new.id, new.title, new.body);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS entries_ad AFTER DELETE ON entries BEGIN
        INSERT INTO entries_fts(entries_fts, rowid, id, title, body)
        VALUES ('delete', old.rowid, old.id, old.title, old.body);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS entries_au AFTER UPDATE ON entries BEGIN
        INSERT INTO entries_fts(entries_fts, rowid, id, title, body)
        VALUES ('delete', old.rowid, old.id, old.title, old.body);
        INSERT INTO entries_fts(rowid, id, title, body)
        VALUES (new.rowid, new.id, new.title, new.body);
      END;
    ''');

    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS characters_fts USING fts5(
        id UNINDEXED,
        name,
        relation,
        content='characters',
        content_rowid='rowid'
      );
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS characters_ai AFTER INSERT ON characters BEGIN
        INSERT INTO characters_fts(rowid, id, name, relation)
        VALUES (new.rowid, new.id, new.name, new.relation);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS characters_ad AFTER DELETE ON characters BEGIN
        INSERT INTO characters_fts(characters_fts, rowid, id, name, relation)
        VALUES ('delete', old.rowid, old.id, old.name, old.relation);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS characters_au AFTER UPDATE ON characters BEGIN
        INSERT INTO characters_fts(characters_fts, rowid, id, name, relation)
        VALUES ('delete', old.rowid, old.id, old.name, old.relation);
        INSERT INTO characters_fts(rowid, id, name, relation)
        VALUES (new.rowid, new.id, new.name, new.relation);
      END;
    ''');
  }
}

