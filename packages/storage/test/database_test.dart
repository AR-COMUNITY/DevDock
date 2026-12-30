import 'dart:io';

import 'package:devdock_storage/devdock_storage.dart';
import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:test/test.dart';

import 'support.dart';

/// Migrates, then fails like a broken migration would.
class _BrokenMigration extends AppDatabase {
  _BrokenMigration(super.executor);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      await customStatement('DROP TABLE projects');
      throw StateError('broken');
    },
  );
}

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('devdock_db');
    file = File('${dir.path}/devdock.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  void writeOld(int version) {
    final db = sqlite3.open(file.path)
      ..execute(File('test/fixtures/v$version.sql').readAsStringSync());
    db.close();
  }

  void writeV1() => writeOld(1);

  List<Object?> schemaOf(File file) {
    final db = sqlite3.open(file.path);
    final rows = db.select(
      'SELECT type, name, sql FROM sqlite_master ORDER BY type, name',
    );
    final result = [for (final row in rows) row.values];
    db.close();
    return result;
  }

  test('data survives a restart, secrets are not in the file', () async {
    final first = Store(await openAppDatabase(file));
    final workspace = await first.workspaces.create('Work');
    await first.project(workspace, 'App');
    await first.connect(workspace);
    await first.db.close();

    for (final entry in dir.listSync().whereType<File>()) {
      final content = String.fromCharCodes(entry.readAsBytesSync());
      expect(content, isNot(contains(sentinel)), reason: entry.path);
    }

    final second = Store(await openAppDatabase(file));
    addTearDown(second.db.close);
    expect((await second.workspaces.all()).single.name, 'Work');
    expect(await second.projects.watchIn(workspace.id).first, hasLength(1));
    expect(await second.connections.hasSecrets(), isTrue);
  });

  test('version 1 migrates with its data and keeps a copy', () async {
    writeV1();
    final store = Store(await openAppDatabase(file));
    final workspace = (await store.workspaces.all()).single;
    expect(workspace.name, 'Old workspace');
    final project = (await store.projects.watchIn(workspace.id).first).single;
    expect(project.defaultEnvironmentId?.value, 'e1');
    // Tables added by the migration work.
    await store.settings.save(const DeviceSettings(readOnly: true));
    expect((await store.settings.load()).readOnly, isTrue);
    await store.db.close();

    final copy = sqlite3.open('${file.path}.v1.bak');
    expect(copy.userVersion, 1);
    expect(copy.select('SELECT name FROM workspaces').single.values, [
      'Old workspace',
    ]);
    copy.close();
  });

  test('version 2 keeps its builds', () async {
    writeOld(2);
    final store = Store(await openAppDatabase(file));
    addTearDown(store.db.close);
    final workspace = (await store.workspaces.all()).single;
    final data = await store.data.watch(workspace.id).first;
    final build = data.projects.single.main!.live!;
    expect(build.message, 'Old build');
    expect(build.name == null, isTrue);
  });

  for (final version in [1, 2]) {
    test('a file of version $version gets the schema of a new one', () async {
      writeOld(version);
      await (await openAppDatabase(file)).close();
      final fresh = File('${dir.path}/fresh.sqlite');
      await (await openAppDatabase(fresh)).close();
      expect(schemaOf(file), schemaOf(fresh));
    });
  }

  test('a failed migration puts the original back', () async {
    writeV1();
    await expectLater(
      openAppDatabase(file, create: _BrokenMigration.new),
      throwsA(anything),
    );
    final db = sqlite3.open(file.path);
    expect(db.userVersion, 1);
    expect(db.select('SELECT name FROM projects'), hasLength(1));
    db.close();
    // The next start can migrate normally.
    await (await openAppDatabase(file)).close();
  });

  test('a file from a newer version is refused and left alone', () async {
    sqlite3.open(file.path)
      ..execute('CREATE TABLE future (id INTEGER)')
      ..userVersion = AppDatabase.currentSchema + 1
      ..close();
    final before = file.readAsBytesSync();
    await expectLater(
      openAppDatabase(file),
      failsWith(StorageError.newerSchema),
    );
    expect(file.readAsBytesSync(), before);
  });
}
