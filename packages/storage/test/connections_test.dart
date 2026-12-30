import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late Store store;
  late Workspace workspace;
  setUp(() async {
    store = Store();
    workspace = await store.workspaces.create('Work');
  });
  tearDown(() => store.db.close());

  Future<Connection> only() async =>
      (await store.connections.watchIn(workspace.id).first).single;

  test('a failing vault blocks new connections and saves nothing', () async {
    store.vault.isAvailable = false;
    await expectLater(store.connect(workspace), throwsA(isA<VaultException>()));
    expect(await store.connections.watchIn(workspace.id).first, isEmpty);
    expect(await store.connections.hasSecrets(), isFalse);
  });

  test('start-up skips the vault until it holds something', () async {
    expect(await store.connections.mayHaveSecrets(), isFalse);
    final connection = await store.connect(workspace);
    expect(await store.connections.mayHaveSecrets(), isTrue);
    await store.connections.disconnect(connection.id);
    await store.connections.reconcile();
    expect(await store.connections.mayHaveSecrets(), isFalse);
  });

  test('giving up on secrets keeps metadata and cleans up later', () async {
    await store.connect(workspace);
    store.vault.isAvailable = false;
    await store.connections.forgetSecrets();
    expect((await only()).state, LinkState.needsRelink);

    store.vault.isAvailable = true;
    await store.connections.reconcile();
    expect(await store.vault.refs(), isEmpty);
  });

  test('a failed save removes the secret again', () async {
    const gone = Workspace(id: WorkspaceId('gone'), name: 'Gone');
    await expectLater(store.connect(gone), throwsA(isA<Exception>()));
    expect(await store.vault.refs(), isEmpty);
    expect(await store.connections.hasSecrets(), isFalse);
  });

  test('connecting a known account replaces its secret', () async {
    final first = await store.connect(workspace);
    final again = await store.connect(workspace);
    expect(again.id, first.id);
    expect(await store.vault.refs(), hasLength(1));
    final other = await store.connect(workspace, account: 'vps-2');
    expect(other.id, isNot(first.id));
  });

  test('reconcile removes orphans and flags missing secrets', () async {
    await store.connect(workspace);
    await store.vault.write(const SecretRef('orphan'), sentinel);
    await store.connections.reconcile();
    expect(await store.vault.refs(), hasLength(1));
    expect((await only()).state, LinkState.connected);

    await store.vault.delete((await store.vault.refs()).single);
    await store.connections.reconcile();
    expect((await only()).state, LinkState.needsRelink);
  });

  test('reconcile changes nothing while the vault is unavailable', () async {
    await store.connect(workspace);
    store.vault.isAvailable = false;
    final before = await store.dump();
    await expectLater(
      store.connections.reconcile(),
      throwsA(isA<VaultException>()),
    );
    expect(await store.dump(), before);
  });

  test('disconnect deletes the secret and keeps the links', () async {
    final project = await store.project(workspace, 'App');
    final connection = await store.connect(workspace);
    await store.bind(project, await store.server(connection));
    expect(
      (await store.connections.projectsUsing(connection.id)).single.name,
      'App',
    );

    store.vault.isAvailable = false;
    await expectLater(
      store.connections.disconnect(connection.id),
      throwsA(isA<VaultException>()),
    );
    expect((await only()).state, LinkState.connected);

    store.vault.isAvailable = true;
    await store.connections.disconnect(connection.id);
    expect((await only()).state, LinkState.disconnected);
    expect(await store.vault.refs(), isEmpty);
    expect(await store.connections.readSecret(connection.id), isNull);
    expect(await store.connections.projectsUsing(connection.id), hasLength(1));
  });

  test('a refused secret asks for a new one and is replaced by it', () async {
    final store = Store();
    addTearDown(store.db.close);
    final workspace = await store.workspaces.create('Work');
    final connection = await store.connect(workspace);
    expect(await store.connections.markRejected(connection.id), isTrue);
    expect(await store.connections.markRejected(connection.id), isFalse);
    final waiting =
        (await store.connections.watchIn(workspace.id).first).single;
    expect(waiting.state, LinkState.needsRelink);

    final again = await store.connect(workspace);
    expect(again.id, connection.id);
    expect(again.state, LinkState.connected);
    expect(await store.vault.refs(), hasLength(1));
  });
}
