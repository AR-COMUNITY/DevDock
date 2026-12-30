import 'dart:io';

import 'package:devdock_storage/src/failures.dart';
import 'package:devdock_storage/src/tables.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' show OpenMode, sqlite3;

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Workspaces,
    Projects,
    Environments,
    Connections,
    WorkspaceConnections,
    Resources,
    Bindings,
    Deployments,
    Activities,
    Snapshots,
    Preferences,
    DeviceSettings,
    ActionRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Isolated and gone when closed. Used by the demo and tests.
  factory AppDatabase.memory() {
    // The demo runs next to the live database, each on its own executor.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  }

  static const currentSchema = 3;

  @override
  int get schemaVersion => currentSchema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) {
        await m.createTable(snapshots);
        await m.createTable(preferences);
        await m.createTable(deviceSettings);
        await m.createTable(actionRecords);
      }
      if (from < 3) await m.addColumn(deployments, deployments.name);
      final broken = await customSelect('PRAGMA foreign_key_check').get();
      if (broken.isNotEmpty) throw StateError('Broken references');
    }),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

/// Opens [file], migrating it when needed.
///
/// Before a migration the file is copied next to the original. When the
/// migration fails the original is put back and the error is rethrown; data
/// is never reset.
Future<AppDatabase> openAppDatabase(
  File file, {
  AppDatabase Function(QueryExecutor executor) create = AppDatabase.new,
}) async {
  File? copy;
  if (file.existsSync()) {
    final version = _schemaOf(file);
    if (version > AppDatabase.currentSchema) {
      throw const StorageFailure(StorageError.newerSchema);
    }
    if (version > 0 && version < AppDatabase.currentSchema) {
      copy = File('${file.path}.v$version.bak');
      _copyDatabase(file, copy);
    }
  } else {
    file.parent.createSync(recursive: true);
  }

  final database = create(NativeDatabase.createInBackground(file));
  try {
    // The first query runs the migration.
    await database.customSelect('SELECT 1').get();
    return database;
  } catch (_) {
    await database.close().catchError((_) {});
    if (copy != null) {
      for (final suffix in ['-wal', '-shm', '-journal']) {
        final extra = File('${file.path}$suffix');
        if (extra.existsSync()) extra.deleteSync();
      }
      copy.copySync(file.path);
    }
    rethrow;
  }
}

int _schemaOf(File file) {
  final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
  try {
    return db.userVersion;
  } finally {
    db.close();
  }
}

/// VACUUM INTO also includes changes that are still in a write-ahead log.
void _copyDatabase(File source, File target) {
  if (target.existsSync()) target.deleteSync();
  final db = sqlite3.open(source.path);
  try {
    db.execute('VACUUM INTO ?', [target.path]);
  } finally {
    db.close();
  }
}
