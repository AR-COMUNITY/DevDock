import 'package:devdock/app/app_environment.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_github/devdock_provider_github.dart';
import 'package:devdock_provider_github/fake.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_storage/devdock_storage.dart';

import 'helpers.dart';

const otherToken = 'fake-token-of-a-colleague';
const teamToken = 'fake-token-for-the-team';

final _start = DateTime.utc(2026, 12, 30, 3, 25);
DateTime _ago(int minutes) => _start.subtract(Duration(minutes: minutes));

String _sha(String start) => start.padRight(40, '0');

List<FakeRepository> _repositories() => [
  FakeRepository(
    101,
    'arifzyn',
    'shop',
    ownerId: 1,
    isPrivate: true,
    commits: [(_sha('a1b2c3d'), 'feat: add cart', _ago(5))],
    pushes: [(9001, _sha('a1b2c3d'), _ago(5))],
    pulls: [
      const FakePull(12, 'Add wishlist', isOpen: true),
      FakePull(11, 'Add cart', mergedAt: _ago(6)),
    ],
    runs: [
      FakeRun(
        501,
        sha: _sha('a1b2c3d'),
        startedAt: _ago(4),
        title: 'feat: add cart',
      ),
      FakeRun(
        500,
        sha: _sha('9f8e7d6'),
        startedAt: _ago(50),
        conclusion: 'failure',
        title: 'fix: totals',
        log: const ['npm test', '##[error]Process completed with exit code 1.'],
      ),
    ],
  ),
  FakeRepository(102, 'arifzyn', 'notes', ownerId: 1),
  FakeRepository(
    103,
    'dock-team',
    'api',
    ownerId: 30,
    isPrivate: true,
    commits: [(_sha('c0ffee1'), 'build: new image', _ago(2))],
    runs: [
      FakeRun(
        601,
        sha: _sha('c0ffee1'),
        startedAt: _ago(2),
        conclusion: 'failure',
        title: 'build: new image',
        log: const ['docker build .', '##[error]API_URL is required'],
      ),
    ],
  ),
  FakeRepository(
    201,
    'aoyami',
    'shop',
    ownerId: 2,
    isPrivate: true,
    commits: [(_sha('b0b0b0b'), 'chore: update', _ago(20))],
    runs: [
      FakeRun(
        701,
        sha: _sha('b0b0b0b'),
        startedAt: _ago(20),
        status: 'in_progress',
        title: 'chore: update',
      ),
    ],
  ),
];

/// Two people who both own `shop`, and a team that both can see.
FakeGitHub fakeGitHub() => FakeGitHub(
  accounts: {
    sentinel: FakeAccount(1, 'arifzyn', repositories: {101, 102}),
    teamToken: FakeAccount(1, 'arifzyn', repositories: {103}),
    otherToken: FakeAccount(2, 'aoyami', repositories: {103, 201}),
  },
  repositories: _repositories(),
);

/// The live app with GitHub answered from memory.
class GitHubWorld {
  final server = fakeGitHub();
  final device = FakeDevice();
  late final http = FaultInjector(server);
  late final Workspace workspace;

  Future<AppEnvironment> start() async {
    workspace = await device.workspaces.create('Work');
    return reopen();
  }

  Future<AppEnvironment> reopen() => device.start(
    providers: ProviderRegistry([
      GitHubProvider(
        TransportDeps(secrets: device.secrets, http: http, sleep: (_) async {}),
      ),
    ]),
  );

  String at(String path) => '/w/${workspace.id.value}/$path';

  Future<WorkspaceData> data([WorkspaceId? id]) =>
      WorkspaceDataRepository(device.database).read(id ?? workspace.id);

  /// A connected account with some of its repositories imported.
  Future<Connection> connect(
    String token, {
    Map<int, String> projects = const {},
  }) async {
    final account = server.accounts[token]!;
    final visible = [
      for (final repo in server.repositories)
        if (account.repositories.contains(repo.id)) repo,
    ];
    final connection = await device.connections.connect(
      workspace.id,
      NewConnection(
        provider: GitHubProvider.id,
        externalAccountId: '${account.id}',
        label: account.login,
      ),
      token,
    );
    final resources = ResourceRepository(device.database, device.clock);
    await resources.upsertAll(connection.id, [
      for (final repo in visible)
        RemoteResource(
          kind: 'repository',
          remoteId: '${repo.id}',
          safeName: repo.fullName,
        ),
    ]);
    for (final resource in await resources.of(connection.id)) {
      final name = projects[int.parse(resource.remoteId)];
      if (name == null) continue;
      final project = await ProjectRepository(
        device.database,
        device.clock,
      ).create(workspace.id, name: name, iconKey: name[0], color: 0xFFC4B5FD);
      await resources.bind(
        Binding(
          environmentId: project.defaultEnvironmentId!,
          resourceId: resource.id,
          role: 'source',
        ),
      );
    }
    return connection;
  }
}
