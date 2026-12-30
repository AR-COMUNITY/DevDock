import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_github/devdock_provider_github.dart';
import 'package:devdock_provider_github/fake.dart';
import 'package:devdock_provider_github/src/job_log.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_provider_testing/devdock_provider_testing.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2026, 12, 30, 3);
const _head = 'a1b2c3d4e5f60718293a4b5c6d7e8f9012345678';

DateTime _ago(int minutes) => _now.subtract(Duration(minutes: minutes));

/// Two people who both own a repository named `shop`.
FakeGitHub _server() => FakeGitHub(
  accounts: {
    sentinel: FakeAccount(1, 'arifzyn', repositories: {101, 102, 103}),
    'other': FakeAccount(2, 'aoyami', repositories: {201}),
  },
  repositories: [
    FakeRepository(
      101,
      'arifzyn',
      'shop',
      ownerId: 1,
      isPrivate: true,
      commits: [(_head, 'feat: add cart\n\nLonger text', _ago(5))],
      pushes: [(9001, _head, _ago(5))],
      pulls: [
        const FakePull(12, 'Add wishlist', isOpen: true),
        FakePull(11, 'Add cart', mergedAt: _ago(6)),
        const FakePull(10, 'Closed without merge'),
      ],
      runs: [
        FakeRun(
          501,
          sha: _head,
          startedAt: _ago(4),
          conclusion: 'failure',
          title: 'feat: add cart',
          log: const [
            '##[group]Run npm test',
            'npm test',
            '##[endgroup]',
            '##[error]Process completed with exit code 1.',
          ],
        ),
        FakeRun(
          502,
          sha: _head,
          startedAt: _ago(5),
          workflow: 'Lint',
          status: 'in_progress',
        ),
        FakeRun(503, sha: 'f' * 40, startedAt: _ago(9), headRepository: 999),
        FakeRun(504, sha: 'b' * 40, startedAt: _ago(60)),
        FakeRun(
          505,
          sha: 'c' * 40,
          startedAt: _ago(90),
          conclusion: 'something_new',
        ),
      ],
    ),
    FakeRepository(102, 'arifzyn', 'empty', ownerId: 1),
    FakeRepository(103, 'dock-team', 'api', ownerId: 30, isArchived: true),
    FakeRepository(201, 'aoyami', 'shop', ownerId: 2, isPrivate: true),
  ],
);

void main() {
  runProviderContract(
    'github',
    ProviderContract(
      create: GitHubProvider.new,
      server: _server,
      origin: GitHubProvider.origin,
      accountId: '1',
      resourceIds: const {'101', '102', '103'},
      target: const ResourceRef(
        kind: 'repository',
        remoteId: '101',
        name: 'arifzyn/shop',
      ),
      linkHosts: const {FakeGitHub.logHost},
    ),
  );

  late FakeGitHub server;
  late FaultInjector http;
  late TestSecrets secrets;
  late GitHubProvider github;

  setUp(() {
    server = _server();
    http = FaultInjector(server);
    secrets = TestSecrets();
    final clock = TestClock();
    github = GitHubProvider(
      TransportDeps(
        secrets: secrets,
        clock: clock,
        http: http,
        sleep: clock.sleep,
      ),
    );
  });

  RequestContext context({String scopeId = ''}) => RequestContext(
    session: SessionRef.of(const ConnectionId('c1')),
    workspaceId: const WorkspaceId('w1'),
    scopeId: scopeId,
    scope: RequestScope(),
    deadline: TestClock().now().add(const Duration(minutes: 1)),
    fresh: true,
  );

  ResourceRef repo(int id, [String? name]) =>
      ResourceRef(kind: 'repository', remoteId: '$id', name: name);
  Matcher failsWith(ProviderErrorKind kind) =>
      throwsA(isA<ProviderFailure>().having((e) => e.kind, 'kind', kind));
  final shop = repo(101, 'arifzyn/shop');

  group('accounts', () {
    test('two accounts keep repositories with the same name apart', () async {
      final mine = await github.discover(context(), const PageQuery());
      secrets.secret = 'other';
      final theirs = await github.discover(context(), const PageQuery());
      expect({for (final r in mine.items) r.remoteId}, {'101', '102', '103'});
      expect(theirs.items.single.remoteId, '201');
      expect(theirs.items.single.safeName, 'aoyami/shop');
    });

    test('a scope narrows the list to one organization', () async {
      final team = await github.discover(
        context(scopeId: '30'),
        const PageQuery(),
      );
      expect(team.items.single.safeName, 'dock-team/api');
      expect(team.items.single.ownerName, 'dock-team');
    });

    test('a revoked token is reported as such', () async {
      server.accounts.remove(sentinel);
      await expectLater(
        github.identify(context()),
        failsWith(ProviderErrorKind.unauthorized),
      );
    });
  });

  group('repository', () {
    test('has its branch, commit, pull requests and events', () async {
      final result = await github.repository(context(), shop);
      expect(result.defaultBranch, 'main');
      expect(result.isPrivate, isTrue);
      expect(result.isEmpty, isFalse);
      expect(result.head!.sha, 'a1b2c3d');
      expect(result.head!.message, 'feat: add cart');
      expect(result.openPullRequests.single.number, 12);
      expect(result.denied, isEmpty);
      expect([for (final e in result.events) e.id], ['push/9001', 'merge/11']);
    });

    test('an empty one is not a failure', () async {
      final result = await github.repository(
        context(),
        repo(102, 'arifzyn/empty'),
      );
      expect(result.isEmpty, isTrue);
      expect(result.head, isNull);
      expect(result.events, isEmpty);
    });

    test('a renamed one is found through its old name', () async {
      server.rename(101, 'store');
      final result = await github.repository(context(), shop);
      expect(result.resource.remoteId, '101');
      expect(result.resource.safeName, 'arifzyn/store');
      expect(result.head!.sha, 'a1b2c3d');
    });

    test('a new one with the old name is not mistaken for it', () async {
      server
        ..rename(101, 'store')
        ..repositories.add(FakeRepository(104, 'arifzyn', 'shop', ownerId: 1));
      final result = await github.refresh(context(), shop);
      expect(result.resource.remoteId, '101');
      expect(result.resource.safeName, 'arifzyn/store');
      final builds = await github.history(context(), shop, const PageQuery());
      expect(builds.items, isNotEmpty);
    });

    test('lost access is not an empty answer', () async {
      server.accounts[sentinel]!.repositories.remove(101);
      for (final read in [
        () => github.refresh(context(), shop),
        () => github.repository(context(), shop),
        () => github.history(context(), shop, const PageQuery()),
        () => github.refresh(context(), repo(101)),
      ]) {
        await expectLater(read(), failsWith(ProviderErrorKind.notFound));
      }
    });

    test('missing permissions hide only their part', () async {
      final permissions = server.accounts[sentinel]!.permissions
        ..remove(FakePermission.pullRequests)
        ..remove(FakePermission.actions);
      final result = await github.repository(context(), shop);
      expect(result.denied, {RepositoryPart.pullRequests});
      expect(result.head, isNotNull);
      await expectLater(
        github.history(context(), shop, const PageQuery()),
        failsWith(ProviderErrorKind.forbidden),
      );
      permissions.remove(FakePermission.contents);
      final less = await github.repository(context(), shop);
      expect(less.denied, RepositoryPart.values.toSet());
      expect(less.isEmpty, isFalse);
    });

    test('an exhausted quota is not a missing permission', () async {
      await github.refresh(context(), shop);
      http.always = Fault.status(
        403,
        headers: {
          'x-ratelimit-remaining': '0',
          'x-ratelimit-reset':
              '${TestClock().now().add(const Duration(minutes: 9)).millisecondsSinceEpoch ~/ 1000}',
        },
      );
      await expectLater(
        github.repository(context(), shop),
        failsWith(ProviderErrorKind.rateLimited),
      );
    });

    test('a second look at the same data is answered with 304', () async {
      final first = await github.repository(context(), shop);
      http.requests.clear();
      final second = await github.repository(context(), shop);
      expect(second.head!.sha, first.head!.sha);
      expect(
        http.requests.every((r) => r.headers.containsKey('if-none-match')),
        isTrue,
      );
    });
  });

  group('Actions', () {
    test('success is never reported as a live deployment', () async {
      final page = await github.history(context(), shop, const PageQuery());
      expect(
        {for (final run in page.items) run.remoteId: run.status},
        {
          '501': RemoteStatus.failed,
          '502': RemoteStatus.building,
          // 503 comes from a fork.
          '504': RemoteStatus.passed,
          '505': RemoteStatus.unknown,
        },
      );
      for (final run in page.items) {
        expect(run.isLive, isNull);
        expect(run.environment, isNull);
      }
      expect(page.items.first.name, 'CI');
      expect(page.items.first.sha, 'a1b2c3d');
      expect(page.items.first.duration, const Duration(seconds: 90));
      expect(page.items[1].duration, isNull);
    });

    test('a log is fetched from the other host without the token', () async {
      final log = await github
          .logs(context(), BuildRef(resource: shop, remoteId: '501'))
          .toList();
      expect(
        [for (final line in log) line.text],
        [
          'Job: test',
          'Run npm test',
          'npm test',
          'Error: Process completed with exit code 1.',
        ],
      );
      expect(log[1].time, _ago(4));
      final link = http.requests.singleWhere(
        (r) => r.uri.host == FakeGitHub.logHost,
      );
      expect(link.headers.keys, isNot(contains('authorization')));
      expect('${link.headers}', isNot(contains(sentinel)));
    });

    test('a running job has no log yet', () async {
      final log = await github
          .logs(context(), BuildRef(resource: shop, remoteId: '502'))
          .toList();
      expect(log, isEmpty);
    });
  });

  test('the token page asks for reading only', () {
    final query = {...GitHubProvider.newTokenPage.queryParameters}
      ..remove('name')
      ..remove('description');
    expect(query.values.toSet(), {'read'});
  });

  test('a shortened log says so and drops the broken line', () {
    final lines = parseJobLog(
      'alf a line\n2026-12-30T03:00:00.1234567Z ok\r\n',
      isTruncated: true,
    ).toList();
    expect(lines.map((l) => l.text), [
      'Only the end of this log is shown.',
      'ok',
    ]);
    expect(lines.last.time, isNotNull);
  });
}
