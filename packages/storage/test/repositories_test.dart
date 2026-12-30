import 'package:devdock_core/demo.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late Store store;
  setUp(() => store = Store());
  tearDown(() => store.db.close());

  test('workspaces keep their order and refuse unusable names', () async {
    final a = await store.workspaces.create('  Zeta ');
    await store.workspaces.create('Alpha');
    expect(a.name, 'Zeta');
    expect(
      [for (final w in await store.workspaces.all()) w.name],
      ['Zeta', 'Alpha'],
    );
    await expectLater(
      store.workspaces.create('ALPHA'),
      failsWith(StorageError.nameTaken),
    );
    await expectLater(
      store.workspaces.create('   '),
      failsWith(StorageError.invalidName),
    );
    await expectLater(
      store.workspaces.create('x' * 61),
      failsWith(StorageError.invalidName),
    );
    await store.workspaces.rename(a.id, 'zeta');
    expect((await store.workspaces.all()).first.name, 'zeta');
  });

  test('a project comes with a default environment it owns', () async {
    final workspace = await store.workspaces.create('Work');
    final first = await store.project(workspace, 'My App!');
    final second = await store.project(workspace, 'my app');
    expect((first.slug, second.slug), ('my-app', 'my-app-2'));

    final own = await store.projects.environmentsOf(first.id);
    expect(own.single.id, first.defaultEnvironmentId);
    expect(own.single.kind, EnvironmentKind.production);
    await expectLater(
      store.projects.setDefaultEnvironment(
        first.id,
        second.defaultEnvironmentId!,
      ),
      failsWith(StorageError.notFound),
    );
  });

  test('a failed project creation leaves nothing behind', () async {
    final workspace = await store.workspaces.create('Work');
    final before = await store.dump();
    await expectLater(
      store.projects.create(
        workspace.id,
        name: 'App',
        iconKey: 'A',
        color: 0,
        environments: const [
          NewEnvironment.production,
          NewEnvironment('production', EnvironmentKind.custom),
        ],
      ),
      failsWith(StorageError.nameTaken),
    );
    expect(await store.dump(), before);
  });

  test('archiving is reversible', () async {
    final workspace = await store.workspaces.create('Work');
    final project = await store.project(workspace, 'App');
    await store.projects.archive(project.id);
    expect(await store.projects.watchIn(workspace.id).first, isEmpty);
    expect(
      await store.projects.watchIn(workspace.id, archived: true).first,
      hasLength(1),
    );
    await store.projects.unarchive(project.id);
    expect(await store.projects.watchIn(workspace.id).first, hasLength(1));
  });

  test('a resource cannot be linked across workspaces', () async {
    final work = await store.workspaces.create('Work');
    final home = await store.workspaces.create('Home');
    final outsider = await store.project(home, 'Notes');
    final connection = await store.connect(work);
    final server = await store.server(connection);

    await expectLater(
      store.bind(outsider, server),
      failsWith(StorageError.crossWorkspace),
    );
    expect(await store.db.select(store.db.bindings).get(), isEmpty);

    await store.connections.share(connection.id, home.id);
    await store.bind(outsider, server);
    // Membership cannot be pulled away from under the project.
    await expectLater(
      store.connections.removeFrom(home.id, connection.id),
      failsWith(StorageError.inUse),
    );
  });

  test('scenario D: unlinking one project leaves the others alone', () async {
    final workspace = await store.workspaces.create('Work');
    final one = await store.project(workspace, 'One');
    final two = await store.project(workspace, 'Two');
    final connection = await store.connect(workspace);
    final server = await store.server(connection);
    final link = await store.bind(one, server);
    await store.bind(two, server);
    expect(await store.resources.projectsUsing(server.id), hasLength(2));

    await store.resources.unbind(link);

    final left = await store.resources.projectsUsing(server.id);
    expect(left.map((p) => p.name), ['Two']);
    expect(await store.resources.of(connection.id), hasLength(1));
    expect(await store.connections.readSecret(connection.id), sentinel);
    await expectLater(
      store.resources.delete(server.id),
      failsWith(StorageError.inUse),
    );
  });

  test('the database itself restricts deleting a linked resource', () async {
    final workspace = await store.workspaces.create('Work');
    final project = await store.project(workspace, 'One');
    final server = await store.server(await store.connect(workspace));
    await store.bind(project, server);
    await expectLater(
      store.db.delete(store.db.resources).go(),
      throwsA(isA<Exception>()),
    );
  });

  test('importing the same resources twice adds nothing', () async {
    final workspace = await store.workspaces.create('Work');
    final connection = await store.connect(workspace);
    final before = await store.server(connection);
    final after = await store.server(connection);
    expect(after.id, before.id);
  });

  test('activity older than 30 days is removed', () async {
    final workspace = await store.workspaces.create('Work');
    for (final days in [1, 29, 31]) {
      await store.db
          .into(store.db.activities)
          .insert(
            ActivitiesCompanion.insert(
              workspaceId: workspace.id.value,
              eventKey: '$days',
              time: now.subtract(Duration(days: days)),
              kind: 'deployment',
              safeSummary: 'x',
            ),
          );
    }
    expect(await ActivityRepository(store.db, store.clock).prune(), 1);
  });

  test(
    'device settings survive and unknown values stay on the safe side',
    () async {
      expect((await store.settings.load()).appLock, isFalse);
      await store.settings.save(
        const DeviceSettings(
          appLock: true,
          autoLock: Duration(minutes: 15),
          appearance: AppearanceMode.system,
        ),
      );
      final loaded = await store.settings.load();
      expect(loaded.appLock, isTrue);
      expect(loaded.autoLock, const Duration(minutes: 15));
      expect(loaded.appearance, AppearanceMode.system);

      await store.db.customStatement("UPDATE device_settings SET value = '?'");
      final odd = await store.settings.load();
      expect((odd.appLock, odd.readOnly), (true, true));
      expect(odd.autoLock, const Duration(minutes: 5));
    },
  );

  test('the demo matches its fixture', () async {
    await seedDemo(store.db, DemoData(fixture));
    final all = await store.workspaces.all();
    expect(all.map((w) => w.name), [
      'AR Projects',
      'Personal',
      'Client',
      'Playground',
    ]);
    expect((await store.data.watchProjectCounts().first).values, [6, 2, 2, 3]);

    final data = await store.data.watch(all.first.id).first;
    final statuses = [for (final p in data.active) p.main!.latest!.status];
    expect(statuses, [
      RemoteStatus.ready,
      RemoteStatus.ready,
      RemoteStatus.building,
      RemoteStatus.failed,
      RemoteStatus.ready,
      RemoteStatus.ready,
    ]);
    final youra = data.projects.singleWhere((p) => p.project.name == 'Youra');
    expect(youra.main!.builds.map((d) => d.sha), [
      '7fe91da',
      '2bd9e81',
      '9c4a2de',
      'f1d3c7a',
    ]);
    expect(youra.main!.live!.sha, '2bd9e81');
    expect(youra.main!.latest!.duration, const Duration(seconds: 28));
    final aoyami = data.projects.first;
    expect(aoyami.main!.live!.sha, '8ca21bf');
    expect(aoyami.main!.links, hasLength(5));
    expect(await store.connections.hasSecrets(), isFalse);
  });

  test('builds of a shared resource show up in every project', () async {
    final workspace = await store.workspaces.create('Work');
    final a = await store.project(workspace, 'A');
    final b = await store.project(workspace, 'B');
    final repository = await store.server(await store.connect(workspace));
    for (final project in [a, b]) {
      await store.resources.bind(
        Binding(
          environmentId: project.defaultEnvironmentId!,
          resourceId: repository.id,
          role: 'source',
        ),
      );
    }
    SyncedBuild build(String id, int minutes, {bool isLive = false}) =>
        SyncedBuild(
          remoteId: id,
          environment: EnvironmentKind.production,
          status: RemoteStatus.ready,
          startedAt: now.subtract(Duration(minutes: minutes)),
          isLive: isLive,
        );
    Future<void> sync(List<SyncedBuild> builds) => store.deployments.sync(
      repository.id,
      provider: 'github',
      builds: builds,
    );

    await sync([build('1', 60, isLive: true)]);
    // The next page no longer holds build 1. It stays, but is not live.
    await sync([build('2', 5, isLive: true)]);
    await sync([build('2', 5, isLive: true)]);
    final data = await store.data.watch(workspace.id).first;
    for (final project in data.projects) {
      expect(project.main!.builds.map((d) => d.remoteId), ['2', '1']);
      expect(project.main!.live!.remoteId, '2');
    }
    final activity = await store.activity.watchIn(workspace.id).first;
    expect(activity.map((e) => e.title).toSet(), {'A deployed', 'B deployed'});
    expect(activity, hasLength(4));
  });

  group('runs of a repository', () {
    late Workspace workspace;
    late Project project;
    late Resource repository;

    setUp(() async {
      workspace = await store.workspaces.create('Work');
      project = await store.project(workspace, 'App');
      final connection = await store.connect(workspace, provider: 'github');
      await store.resources.upsertAll(connection.id, const [
        RemoteResource(kind: 'repository', remoteId: '7', safeName: 'me/app'),
      ]);
      repository = (await store.resources.of(connection.id)).single;
      await store.resources.bind(
        Binding(
          environmentId: project.defaultEnvironmentId!,
          resourceId: repository.id,
          role: 'source',
        ),
      );
    });

    SyncedBuild run(
      String id,
      RemoteStatus status,
      int minutes, {
      String name = 'CI',
      String sha = 'aaaaaaa',
    }) => SyncedBuild(
      remoteId: id,
      environment: null,
      name: name,
      sha: sha,
      status: status,
      startedAt: now.subtract(Duration(minutes: minutes)),
    );

    Future<EnvironmentData> sync(List<SyncedBuild> runs) async {
      await store.deployments.sync(
        repository.id,
        provider: 'github',
        builds: runs,
      );
      return (await store.data.watch(workspace.id).first).projects.single.main!;
    }

    test('are never live, and are not called a deployment', () async {
      final main = await sync([run('1', RemoteStatus.passed, 5)]);
      expect(main.latest!.status, RemoteStatus.passed);
      expect(main.live, isNull);
      final event = (await store.activity.watchIn(workspace.id).first).single;
      expect(event.kind, ActivityKind.passed);
      expect(event.title, 'App CI passed');
      expect(event.subtitle, 'CI • aaaaaaa');
    });

    test('a green workflow does not hide a failed one', () async {
      final main = await sync([
        run('3', RemoteStatus.passed, 1, name: 'Lint'),
        run('2', RemoteStatus.failed, 2),
        // Fixed or replaced since: an older attempt and an older commit.
        run('1', RemoteStatus.failed, 9, name: 'Lint'),
        run('0', RemoteStatus.failed, 20, name: 'Docs', sha: 'bbbbbbb'),
      ]);
      expect(main.latest!.remoteId, '2');
      final titles = (await store.activity.watchIn(workspace.id).first).map(
        (e) => e.title,
      );
      expect(titles, ['App CI passed', 'App CI failed']);

      final fixed = await sync([
        run('4', RemoteStatus.passed, 0),
        run('3', RemoteStatus.passed, 1, name: 'Lint'),
        run('2', RemoteStatus.failed, 2),
      ]);
      expect(fixed.latest!.status, RemoteStatus.passed);
    });

    test('the same repository is found through another account', () async {
      final other = await store.connect(
        workspace,
        provider: 'github',
        account: 'colleague',
      );
      final gitlab = await store.connect(workspace, provider: 'gitlab');
      for (final connection in [other, gitlab]) {
        await store.resources.upsertAll(connection.id, const [
          RemoteResource(kind: 'repository', remoteId: '7', safeName: 'me/app'),
        ]);
      }
      Future<List<String>> users(Connection connection) async => [
        for (final user in await store.resources.projectsUsingSame(
          (await store.resources.of(connection.id)).single.id,
        ))
          user.name,
      ];
      expect(await users(other), ['App']);
      expect(await users(gitlab), isEmpty);
    });
  });

  test('environments can be renamed and removed, except the last', () async {
    final workspace = await store.workspaces.create('Work');
    final project = await store.project(workspace, 'App');
    final production = project.defaultEnvironmentId!;
    final preview = await store.projects.addEnvironment(
      project.id,
      const NewEnvironment('Preview', EnvironmentKind.preview),
    );
    await expectLater(
      store.projects.renameEnvironment(preview.id, 'production'),
      failsWith(StorageError.nameTaken),
    );
    await store.projects.renameEnvironment(preview.id, 'Review');
    await store.projects.deleteEnvironment(production);
    final left = (await store.projects.environmentsOf(project.id)).single;
    expect(left.name, 'Review');
    final saved = (await store.projects.watchIn(workspace.id).first).single;
    expect(saved.defaultEnvironmentId, preview.id);
    await expectLater(
      store.projects.deleteEnvironment(preview.id),
      failsWith(StorageError.inUse),
    );
  });

  test('snapshots keep their time and go away with the connection', () async {
    final workspace = await store.workspaces.create('Work');
    final connection = await store.connect(workspace);
    final other = await store.connect(workspace, account: 'vps-2');
    final key = SnapshotRepository.key(connection.id, ['status', 'srv-1']);
    final kept = SnapshotRepository.key(other.id, ['status', 'srv-1']);
    await store.snapshots.write(key, {'status': 'ready'});
    await store.snapshots.write(kept, {'status': 'ready'});
    final saved = (await store.snapshots.read(key))!;
    expect(saved.payload, {'status': 'ready'});
    expect(saved.fetchedAt, now);

    await store.connections.disconnect(connection.id);
    expect(await store.snapshots.read(key), isNull);
    expect(await store.snapshots.read(kept), isNotNull);
  });
}
