import 'dart:convert';
import 'dart:typed_data';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:test/test.dart';

import 'support.dart';

Matcher _rejects(BackupError error) =>
    throwsA(isA<BackupFailure>().having((e) => e.error, 'error', error));

void main() {
  late Store store;
  setUp(() => store = Store());
  tearDown(() => store.db.close());

  /// One workspace with a linked, connected server.
  Future<void> fill() async {
    final workspace = await store.workspaces.create('Work');
    final project = await store.project(workspace, 'App');
    final server = await store.server(await store.connect(workspace));
    await store.bind(project, server);
  }

  Map<String, Object?> dataOf(Uint8List bytes) =>
      (jsonDecode(utf8.decode(bytes)) as Map<String, Object?>)['data']!
          as Map<String, Object?>;

  test('scenario J: restores into an empty install as unlinked', () async {
    await fill();
    final bytes = await store.backups.export();

    final target = Store();
    addTearDown(target.db.close);
    final contents = BackupService.parse(bytes);
    expect(contents.workspaceNames, ['Work']);
    expect((contents.projectCount, contents.connectionCount), (1, 1));
    expect(contents.createdAt, now);
    await target.backups.restore(contents);

    final workspace = (await target.workspaces.all()).single;
    final project = (await target.projects.watchIn(workspace.id).first).single;
    expect(project.defaultEnvironmentId, isNotNull);
    final connection =
        (await target.connections.watchIn(workspace.id).first).single;
    expect(connection.state, LinkState.needsRelink);
    expect(await target.connections.readSecret(connection.id), isNull);
    expect(await target.connections.projectsUsing(connection.id), hasLength(1));
  });

  test(
    'scenario J: importing again adds a copy and keeps the original',
    () async {
      await fill();
      final original = (await store.workspaces.all()).single;
      final contents = BackupService.parse(await store.backups.export());
      await store.backups.restore(contents);
      await store.backups.restore(contents);

      final all = await store.workspaces.all();
      expect(all.map((w) => w.name), ['Work', 'Work 2', 'Work 3']);
      expect(all.first.id, original.id);
      expect({for (final w in all) w.id}, hasLength(3));
      // The account is the same one, and it stays connected.
      final connections = {
        for (final w in all)
          (await store.connections.watchIn(w.id).first).single.id,
      };
      expect(connections, hasLength(1));
      expect(await store.connections.readSecret(connections.single), sentinel);
    },
  );

  test('scenario H: no secret or vault reference reaches a file', () async {
    await fill();
    final ref = (await store.vault.refs()).single.value;
    final text = utf8.decode(await store.backups.export());
    expect(text, isNot(contains(sentinel)));
    expect(text, isNot(contains(ref)));
    expect(text, isNot(contains('secretRef')));
    expect(await store.dump(), isNot(contains(sentinel)));
  });

  test('scenario J: unusable files are refused without any change', () async {
    await fill();
    final good = await store.backups.export();
    final data = dataOf(good);
    final before = await store.dump();

    Uint8List edited(void Function(Map<String, dynamic> data) edit) {
      final copy = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
      edit(copy);
      return sealBackup(copy, createdAt: now);
    }

    final cases = <(Uint8List, BackupError)>[
      (Uint8List(0), .notABackup),
      (Uint8List.fromList([0xff, 0xfe, 0x00]), .notABackup),
      (utf8.encode('{"format":"other"}'), .notABackup),
      (Uint8List.sublistView(good, 0, good.length ~/ 2), .notABackup),
      (sealBackup(data, createdAt: now, version: 2), .unknownVersion),
      (utf8.encode(utf8.decode(good).replaceFirst('"App"', '"Apq"')), .damaged),
      (Uint8List(BackupService.maxBytes + 1), .tooLarge),
      (sealBackup(const {}, createdAt: now), .damaged),
      (edited((d) => d['projects'][0]['name'] = 7), .damaged),
      (edited((d) => d['projects'][0]['name'] = 'x' * 81), .damaged),
      (edited((d) => d['projects'][0]['workspaceId'] = 'gone'), .damaged),
      (edited((d) => d['projects'][0]['defaultEnvId'] = 'gone'), .damaged),
      (edited((d) => d['workspaces'][0]['createdAt'] = 1 << 62), .damaged),
      // A link to an account the workspace does not have.
      (edited((d) => d['workspaceConnections'] = <Object>[]), .damaged),
    ];
    for (final (index, (bytes, error)) in cases.indexed) {
      expect(
        () => BackupService.parse(bytes),
        _rejects(error),
        reason: 'case $index',
      );
    }
    expect(await store.dump(), before);
  });

  test('scenario J: a restore that fails halfway changes nothing', () async {
    await fill();
    final data = dataOf(await store.backups.export());
    // Valid row by row, but the second project repeats a unique slug.
    final projects = data['projects']! as List<Object?>;
    final first = projects.first! as Map<String, Object?>;
    projects.add({...first, 'id': 'other', 'defaultEnvId': null});
    final before = await store.dump();

    final contents = BackupService.parse(sealBackup(data, createdAt: now));
    await expectLater(
      store.backups.restore(contents),
      _rejects(BackupError.damaged),
    );
    expect(await store.dump(), before);
  });
}
