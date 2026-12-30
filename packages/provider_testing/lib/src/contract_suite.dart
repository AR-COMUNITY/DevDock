import 'dart:convert';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_provider_testing/src/test_doubles.dart';
import 'package:dio/dio.dart' show HttpClientAdapter;
import 'package:test/test.dart';

/// A write that the adapter supports, for example one edited field.
final class ContractWrite {
  const ContractWrite({
    required this.operation,
    required this.values,
    required this.editElsewhere,
  });

  final ActionOperation operation;

  /// Must differ from what [ProviderContract.server] returns.
  final Map<String, String> values;

  /// Changes the target on the server, as another person would.
  final void Function(HttpClientAdapter server) editElsewhere;
}

/// Describes one adapter and its fake server to [runProviderContract].
final class ProviderContract {
  const ProviderContract({
    required this.create,
    required this.server,
    required this.origin,
    required this.accountId,
    required this.resourceIds,
    required this.target,
    this.scopeId = '',
    this.pageSize = 2,
    this.linkHosts = const {},
    this.write,
  });

  final ProviderAdapter Function(TransportDeps deps) create;

  /// A fresh server that answers from fixtures.
  final HttpClientAdapter Function() server;
  final Uri origin;
  final String accountId;

  /// All resources, on at least two pages of [pageSize].
  final Set<String> resourceIds;
  final ResourceRef target;
  final String scopeId;
  final int pageSize;

  /// Hosts of short-lived links, which must be opened without the token.
  final Set<String> linkHosts;

  /// Required when the adapter implements [MutationPort].
  final ContractWrite? write;
}

void runProviderContract(String name, ProviderContract contract) => group(
  'contract $name',
  () {
    late HttpClientAdapter server;
    late FaultInjector http;
    late TestClock clock;
    late TestSecrets secrets;
    late RequestScope scope;
    late ProviderAdapter adapter;

    setUp(() {
      server = contract.server();
      http = FaultInjector(server);
      clock = TestClock();
      secrets = TestSecrets();
      scope = RequestScope();
      adapter = contract.create(
        TransportDeps(
          secrets: secrets,
          clock: clock,
          http: http,
          sleep: clock.sleep,
          limits: const TransportLimits(
            attemptTimeout: Duration(milliseconds: 50),
          ),
        ),
      );
    });

    RequestContext context() => RequestContext(
      session: SessionRef.of(const ConnectionId('c1')),
      workspaceId: const WorkspaceId('w1'),
      scopeId: contract.scopeId,
      scope: scope,
      deadline: clock.now().add(const Duration(minutes: 5)),
    );

    Future<PagedItems<RemoteResource>> discoverAll() => collectPages(
      (query) => adapter.discover(context(), query),
      idOf: (r) => (r.kind, r.remoteId),
      limit: contract.pageSize,
      maxPages: 20,
    );

    Set<String> idsOf(PagedItems<RemoteResource> items) => {
      for (final item in items.items) item.remoteId,
    };

    /// Every read the adapter offers.
    final reads = <String, Future<void> Function()>{
      'identify': () => adapter.identify(context()),
      'capabilities': () => adapter.capabilities(context()),
      'discover': () => adapter.discover(context(), const PageQuery()),
      'refresh': () => adapter.refresh(context(), contract.target),
      'repository': () async {
        if (adapter case final RepositoryReader reader) {
          await reader.repository(context(), contract.target);
        }
      },
      'history and logs': () async {
        final reader = adapter;
        if (reader is! DeploymentReader) return;
        final deployments = reader as DeploymentReader;
        final builds = await deployments.history(
          context(),
          contract.target,
          const PageQuery(),
        );
        expect(builds.items, isNotEmpty);
        await deployments
            .logs(
              context(),
              BuildRef(
                resource: contract.target,
                remoteId: builds.items.first.remoteId,
              ),
            )
            .drain<void>();
      },
    };

    test('reports the stable account ID', () async {
      final account = await adapter.identify(context());
      expect(account.externalAccountId, contract.accountId);
    });

    test('reads all pages', () async {
      final all = await discoverAll();
      expect(all.isComplete, isTrue);
      expect(all.items, hasLength(contract.resourceIds.length));
      expect(idsOf(all), contract.resourceIds);
      expect(http.requests.length, greaterThan(1));
    });

    test('ignores unknown fields and repeated entries', () async {
      http.rewrite = _disturbBody;
      final all = await discoverAll();
      expect(all.items, hasLength(contract.resourceIds.length));
      expect(idsOf(all), contract.resourceIds);
      for (final read in reads.values) {
        await read();
      }
    });

    test('stops when a cursor comes back', () async {
      http.repeatFirst = true;
      final all = await discoverAll();
      expect(all.end, PagesEnd.cursorLoop);
      expect(http.requests.length, lessThan(5));
    });

    for (final MapEntry(key: name, value: read) in reads.entries) {
      test('$name only reads and keeps the token in its header', () async {
        await read();
        for (final request in http.requests) {
          expect(request.isWrite, isFalse);
          expect('${request.uri}', isNot(contains(sentinel)));
          if (contract.linkHosts.contains(request.uri.host)) {
            expect('${request.headers}', isNot(contains(sentinel)));
            expect(request.headers, isNot(contains('authorization')));
            continue;
          }
          expect(request.uri.origin, contract.origin.origin);
          expect(request.headers['authorization'], contains(sentinel));
        }
      });

      test('$name survives answers it does not understand', () async {
        for (final body in const [
          '',
          'null',
          '[]',
          '{}',
          '[1]',
          '"text"',
          '<html>$sentinel</html>',
        ]) {
          http.rewrite = (_) => body;
          try {
            await read();
          } on ProviderFailure catch (e) {
            expect('$e', isNot(contains(sentinel)));
          } on TestFailure {
            // The adapter answered with an empty list.
          }
        }
      });
    }

    for (final (status, kind, attempts) in const [
      (401, ProviderErrorKind.unauthorized, 1),
      (403, ProviderErrorKind.forbidden, 1),
      (404, ProviderErrorKind.notFound, 1),
      (409, ProviderErrorKind.conflict, 1),
      (429, ProviderErrorKind.rateLimited, 3),
      (500, ProviderErrorKind.unavailable, 3),
      (503, ProviderErrorKind.unavailable, 3),
    ]) {
      test('a $status becomes ${kind.name}', () async {
        http.always = Fault.status(
          status,
          body: '{"message":"$sentinel"}',
          headers: {if (status == 429) 'retry-after': '2'},
        );
        await expectLater(
          adapter.discover(context(), const PageQuery()),
          throwsA(
            isA<ProviderFailure>()
                .having((e) => e.kind, 'kind', kind)
                .having((e) => '$e', 'text', isNot(contains(sentinel))),
          ),
        );
        expect(http.requests, hasLength(attempts));
      });
    }

    test('never follows a redirect to another origin', () async {
      http.always = const Fault.status(
        302,
        headers: {'location': 'https://elsewhere.invalid/x'},
      );
      await expectLater(
        adapter.discover(context(), const PageQuery()),
        _failsWith(ProviderErrorKind.blockedOrigin),
      );
      expect(http.requests, hasLength(1));
    });

    test('sends nothing after the scope has ended', () async {
      scope.cancel();
      for (final MapEntry(key: name, value: read) in reads.entries) {
        if (name == 'repository' && adapter is! RepositoryReader) continue;
        await expectLater(read(), _failsWith(ProviderErrorKind.canceled));
      }
      expect(http.requests, isEmpty);
    });

    test('is honest about writing', () async {
      final allowed = (await adapter.capabilities(context())).allowed;
      if (adapter is MutationPort) {
        expect(contract.write, isNotNull, reason: 'describe a write');
      } else {
        expect(allowed.where((c) => c.isWrite), isEmpty);
      }
    });

    final write = contract.write;
    if (write == null) return;

    group('write', () {
      late TestConditions conditions;
      late TestActionLog log;
      late ActionRunner runner;

      setUp(() {
        conditions = TestConditions(adapter, clock);
        log = TestActionLog();
        runner = ActionRunner(conditions: conditions, log: log, clock: clock);
      });

      Future<ActionIntent> review() => runner.prepare(
        ActionRequest(
          operation: write.operation,
          target: ActionTarget(
            providerId: adapter.providerId,
            connectionId: const ConnectionId('c1'),
            workspaceId: const WorkspaceId('w1'),
            scopeId: contract.scopeId,
            kind: contract.target.kind,
            remoteId: contract.target.remoteId,
            name: 'target',
          ),
          scope: scope,
          values: write.values,
        ),
      );

      Future<ActionOutcome> confirm(ActionIntent intent) =>
          runner.confirm(intent, adapter as MutationPort, typedName: 'target');

      test('a review alone writes nothing', () async {
        expect((await review()).changes, isNotEmpty);
        expect(http.writes, 0);
      });

      test('writes once and is confirmed by a fresh read', () async {
        final intent = await review();
        final both = await Future.wait([confirm(intent), confirm(intent)]);
        expect(both.map((o) => o.result), [
          ActionResult.confirmed,
          ActionResult.confirmed,
        ]);
        expect(http.writes, 1);
        expect(log.lines.join('\n'), isNot(contains(sentinel)));
        for (final value in write.values.values) {
          expect(log.lines.join('\n'), isNot(contains(value)));
        }
      });

      final blockers = <String, void Function()>{
        'read-only mode': () => conditions.isReadOnly = true,
        'the lock': () => conditions.isLocked = true,
        'a workspace switch': () => scope.cancel(),
        'a lost membership': () => conditions.member = false,
        'an edit made elsewhere': () => write.editElsewhere(server),
      };
      for (final MapEntry(key: name, value: block) in blockers.entries) {
        test('$name stops the write', () async {
          final intent = await review();
          block();
          await expectLater(confirm(intent), throwsA(isA<ActionRefused>()));
          expect(http.writes, 0);
        });
      }

      for (final applied in [true, false]) {
        test('a timeout stays unknown (applied: $applied)', () async {
          final intent = await review();
          http.onlyWrites = Fault.hang(applied: applied);
          final outcome = await confirm(intent);
          expect(outcome.result, ActionResult.unknown);
          expect(outcome.error, ProviderErrorKind.timeout);
          expect(http.writes, 1);
          expect(
            await runner.verify(intent, scope),
            applied ? ActionResult.confirmed : ActionResult.unknown,
          );
          expect(http.writes, 1);
        });
      }

      for (final (status, result) in const [
        (307, ActionResult.failed),
        (401, ActionResult.failed),
        (403, ActionResult.failed),
        (409, ActionResult.failed),
        (429, ActionResult.failed),
        (500, ActionResult.unknown),
        (504, ActionResult.unknown),
      ]) {
        test('a $status on a write is ${result.name}, once', () async {
          final intent = await review();
          secrets.renewed = 'other';
          http.onlyWrites = Fault.status(
            status,
            headers: const {'location': '/elsewhere'},
          );
          expect((await confirm(intent)).result, result);
          expect(http.writes, 1);
          expect(secrets.renewals, 0);
        });
      }
    });
  },
);

Matcher _failsWith(ProviderErrorKind kind) =>
    throwsA(isA<ProviderFailure>().having((e) => e.kind, 'kind', kind));

/// Leaves alone what is not JSON, such as a log or an empty answer.
String _disturbBody(String body) {
  try {
    return jsonEncode(_disturb(jsonDecode(body)));
  } on FormatException {
    return body;
  }
}

/// Adds a field to every object and repeats the first object of every list.
Object? _disturb(Object? json) => switch (json) {
  final Map<String, Object?> map => {
    for (final MapEntry(:key, :value) in map.entries) key: _disturb(value),
    'x_unknown': {'nested': true},
  },
  final List<Object?> list => [
    for (final item in list) _disturb(item),
    if (list.firstOrNull case final Map<String, Object?> first) _disturb(first),
  ],
  _ => json,
};
