import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late Store store;
  late ActionLogRepository log;

  setUp(() {
    store = Store();
    log = ActionLogRepository(store.db, store.clock);
  });
  tearDown(() => store.db.close());

  Future<Map<String, String>> results() async => {
    for (final row in await store.db.select(store.db.actionRecords).get())
      row.requestId: row.result,
  };

  test('an action cut off by a crash becomes unknown', () async {
    for (final (id, age) in [('a', 0), ('b', 0), ('old', 31)]) {
      await log.started(
        requestId: id,
        target: 'w1/c1/dns/1',
        operation: 'dns.update',
        time: now.subtract(Duration(days: age)),
      );
    }
    await log.finished('b', ActionResult.confirmed, providerRequestId: 'r1');
    await log.recover();
    expect(await results(), {'a': 'unknown', 'b': 'confirmed'});
  });

  group('target', () {
    late Workspace one;
    late Workspace two;
    late Project project;
    late Connection connection;

    setUp(() async {
      one = await store.workspaces.create('One');
      two = await store.workspaces.create('Two');
      project = await store.project(one, 'Aoyami');
      connection = await store.connect(one);
      await store.bind(project, await store.server(connection));
    });

    ActionTarget target({
      Workspace? workspace,
      String provider = 'ssh',
      String scope = '',
      ProjectId? projectId,
      EnvironmentId? environment,
      EnvironmentKind? kind,
    }) => ActionTarget(
      providerId: provider,
      connectionId: connection.id,
      workspaceId: (workspace ?? one).id,
      scopeId: scope,
      projectId: projectId,
      environmentId: environment,
      environmentKind: kind,
      kind: 'server',
      remoteId: 'srv-1',
      name: 'Main VPS',
    );

    test('must stay inside its workspace, account and environment', () async {
      final environment = project.defaultEnvironmentId!;
      const production = EnvironmentKind.production;
      final other = await store.project(one, 'Unlinked');
      final cases = {
        target(): true,
        target(projectId: project.id): true,
        target(environment: environment, kind: production): true,
        target(workspace: two): false,
        target(provider: 'github'): false,
        target(scope: 'team'): false,
        target(projectId: other.id): false,
        target(projectId: other.id, environment: environment, kind: production):
            false,
        // The kind decides whether the name must be typed.
        target(environment: environment, kind: EnvironmentKind.preview): false,
        target(environment: environment): false,
        target(kind: EnvironmentKind.preview): false,
      };
      var index = 0;
      for (final MapEntry(key: target, value: valid) in cases.entries) {
        expect(
          await store.resources.isValidTarget(target),
          valid,
          reason: 'case ${index++}',
        );
      }
    });

    test('needs a connected account', () async {
      await store.connections.disconnect(connection.id);
      expect(await store.resources.isValidTarget(target()), isFalse);
    });

    test('lists every project that shares it', () async {
      final second = await store.project(one, 'AR API');
      await store.bind(
        second,
        (await store.resources.of(connection.id)).single,
      );
      final using = await store.resources.projectsUsingTarget(target());
      expect(using.map((p) => p.name), ['AR API', 'Aoyami']);
    });
  });
}
