import 'dart:async';

import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/features/actions/application/action_providers.dart';
import 'package:devdock/features/actions/application/vault_secrets.dart';
import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// The whole path of a write with the real database, settings and lock.
void main() {
  late FakeDevice device;
  late FaultInjector http;
  late FakeProvider adapter;
  late ProviderContainer container;
  late Workspace workspace;
  late Workspace other;
  late Connection connection;

  setUp(() async {
    device = FakeDevice();
    http = FaultInjector(FakeCloud());
    adapter = FakeProvider(
      TransportDeps(
        secrets: VaultSecrets(device.connections),
        clock: device.clock,
        http: http,
      ),
    );
    workspace = await device.workspaces.create('AR Projects');
    other = await device.workspaces.create('Personal');
    connection = await device.connections.connect(
      workspace.id,
      const NewConnection(
        provider: FakeProvider.id,
        externalAccountId: '7',
        label: 'Demo',
      ),
      sentinel,
    );
    container = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(
          await AppEnvironment.load(
            mode: AppMode.live,
            clock: device.clock,
            idleClock: device.clock,
            database: device.database,
            vault: device.vault,
            deviceAuth: device.auth,
            backupFiles: device.files,
            providers: ProviderRegistry([adapter]),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(requestScopeProvider(workspace.id), (_, _) {});
  });

  Future<ActionIntent> review({WorkspaceId? within}) => container
      .read(actionRunnerProvider)
      .prepare(
        ActionRequest(
          operation: FakeProvider.edit,
          target: ActionTarget(
            providerId: FakeProvider.id,
            connectionId: connection.id,
            workspaceId: within ?? workspace.id,
            kind: 'project',
            remoteId: '101',
            name: 'aoyami-web',
          ),
          scope: container.read(requestScopeProvider(workspace.id)),
          values: const {'note': 'edited-value'},
        ),
      );

  Future<ActionOutcome> confirm(ActionIntent intent) =>
      container.read(actionRunnerProvider).confirm(intent, adapter);

  Matcher refused(ActionRefusal reason) =>
      throwsA(isA<ActionRefused>().having((e) => e.reason, 'reason', reason));

  test(
    'a confirmed write uses the vault and is logged without values',
    () async {
      expect((await confirm(await review())).result, ActionResult.confirmed);
      expect(http.writes, 1);
      expect(http.requests.last.headers['authorization'], 'Bearer $sentinel');
      final rows = await device.database
          .customSelect('SELECT * FROM action_records')
          .get();
      expect(rows.single.data['result'], 'confirmed');
      expect('${rows.single.data}', isNot(contains('edited-value')));
      expect('${rows.single.data}', isNot(contains(sentinel)));
    },
  );

  test('read-only mode in Settings stops every write', () async {
    final intent = await review();
    await container
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(readOnly: true));
    await expectLater(confirm(intent), refused(ActionRefusal.readOnly));
    await expectLater(review(), refused(ActionRefusal.readOnly));
    expect(http.writes, 0);
  });

  test('the app lock stops a reviewed write, also after unlocking', () async {
    await container
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(appLock: true));
    final intent = await review();
    final lock = container.read(lockProvider.notifier)..lock();
    await expectLater(confirm(intent), refused(ActionRefusal.locked));
    await lock.unlock();
    await container.pump();
    await expectLater(confirm(intent), refused(ActionRefusal.contextChanged));
    expect(http.writes, 0);
  });

  test('another workspace cannot use the connection', () async {
    await expectLater(
      review(within: other.id),
      refused(ActionRefusal.notMember),
    );
    expect(http.requests, isEmpty);
  });

  test('nothing is sent after disconnecting', () async {
    final intent = await review();
    await device.connections.disconnect(connection.id);
    final sent = http.requests.length;
    await expectLater(confirm(intent), refused(ActionRefusal.notMember));
    expect(http.requests, hasLength(sent));
  });

  testWidgets('scenario B: switching the workspace drops a late refresh', (
    tester,
  ) async {
    setWindow(tester, const Size(390, 844));
    await pumpHost(tester, location: '/w/ar-projects/home');
    final app = containerOf(tester);
    final workspaces = app.read(appEnvironmentProvider).workspaces;
    final scope = app.read(requestScopeProvider(workspaces.first.id));
    final slow = Completer<String>();
    final stored = <String>[];
    final refresh = app
        .read(refreshCoordinatorProvider(workspaces.first.id))
        .run('projects', load: (_) => slow.future, commit: stored.add);

    app.read(routerProvider).go('/w/${workspaces.last.id.value}/home');
    await tester.pumpAndSettle();
    slow.complete('stale');
    expect(await refresh, isFalse);
    expect(stored, isEmpty);
    expect(scope.isActive, isFalse);
  });
}
