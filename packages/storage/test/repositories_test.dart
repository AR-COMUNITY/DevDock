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
    await seedDemo(store.db, fixture);
    final all = await store.workspaces.all();
    expect(all.map((w) => w.name), [
      'AR Projects',
      'Personal',
      'Client',
      'Playground',
    ]);
    final counts = [
      for (final w in all) (await store.projects.watchIn(w.id).first).length,
    ];
    expect(counts, [6, 2, 2, 3]);

    final youra = await store.db.select(store.db.deployments).get()
      ..retainWhere((d) => d.resourceId == 'demo-r-vercel-youra')
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    expect(youra.map((d) => d.state), ['failed', 'ready', 'ready', 'canceled']);
    expect(youra.singleWhere((d) => d.isLive).sha, '2bd9e81');
    expect(await store.connections.hasSecrets(), isFalse);
  });
}
