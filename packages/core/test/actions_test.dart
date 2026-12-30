import 'dart:async';

import 'package:devdock_core/devdock_core.dart';
import 'package:test/test.dart';

const sentinel = 'devdock_fake_sentinel_3f9a7c';

class _Clock implements Clock {
  DateTime time = DateTime.utc(2026, 12, 30);

  @override
  DateTime now() => time;
}

class _Log implements ActionLog {
  final entries = <String>[];
  bool broken = false;

  @override
  Future<void> started({
    required String requestId,
    required String target,
    required String operation,
    required DateTime time,
  }) async {
    if (broken) throw Exception('disk full');
    entries.add('$operation $target');
  }

  @override
  Future<void> finished(
    String requestId,
    ActionResult result, {
    String? providerRequestId,
  }) async => entries.add(result.name);
}

/// Conditions and provider in one, so tests can change both.
class _World implements ActionConditions, MutationPort {
  bool member = true;
  Set<Capability> allowed = {Capability.writeDns};
  Map<String, String> fields = {'content': '192.0.2.20', 'ttl': '1'};
  String remoteId = 'record-1';
  List<String> projects = ['Aoyami'];
  int writes = 0;

  /// Runs before each read, to change things between review and write.
  void Function()? onRead;
  Future<void> Function()? onWrite;

  /// Runs while the transport still prepares the write.
  Future<void> Function()? beforeClaim;
  bool rejects = false;
  bool applies = true;

  @override
  bool isLocked = false;
  @override
  bool isReadOnly = false;

  @override
  Future<bool> isMember(ActionTarget target) async => member;

  @override
  Future<Capabilities> capabilities(ActionTarget _, RequestScope _) async =>
      Capabilities(allowed);

  @override
  Future<RemoteState> read(ActionTarget _, RequestScope _) async {
    onRead?.call();
    return RemoteState(remoteId: remoteId, fields: {...fields});
  }

  @override
  Future<List<String>> affectedProjects(ActionTarget _) async => projects;

  @override
  Future<ActionReceipt> execute(ApprovedIntent intent) async {
    await beforeClaim?.call();
    intent.claim(providerId: 'cloudflare');
    writes++;
    if (rejects) {
      intent.markNotApplied();
      throw const ProviderFailure(ProviderErrorKind.conflict);
    }
    await onWrite?.call();
    if (applies) fields = {...fields, ...intent.values};
    return const ActionReceipt(providerRequestId: 'req-1');
  }
}

void main() {
  late _World world;
  late _Log log;
  late _Clock clock;
  late ActionRunner runner;
  late RequestScope scope;

  setUp(() {
    world = _World();
    log = _Log();
    clock = _Clock();
    scope = RequestScope();
    runner = ActionRunner(conditions: world, log: log, clock: clock);
  });

  ActionRequest request({
    ActionRisk risk = ActionRisk.normal,
    EnvironmentKind? environment,
    Map<String, String> values = const {'content': '192.0.2.99'},
    Map<String, String> secrets = const {},
    String provider = 'cloudflare',
  }) => ActionRequest(
    operation: ActionOperation(
      'dns.update',
      capability: Capability.writeDns,
      risk: risk,
    ),
    target: ActionTarget(
      providerId: provider,
      connectionId: const ConnectionId('c1'),
      workspaceId: const WorkspaceId('w1'),
      environmentKind: environment,
      kind: 'dns',
      remoteId: 'record-1',
      name: 'api',
    ),
    scope: scope,
    values: values,
    secretValues: secrets,
  );

  Matcher refused(ActionRefusal reason) =>
      throwsA(isA<ActionRefused>().having((e) => e.reason, 'reason', reason));

  test('a confirmed change is written once and seen again', () async {
    final intent = await runner.prepare(request());
    expect(world.writes, 0);
    final change = intent.changes.single;
    expect(
      (change.field, change.before, change.after),
      ('content', '192.0.2.20', '192.0.2.99'),
    );
    final outcome = await runner.confirm(intent, world);
    expect(outcome.result, ActionResult.confirmed);
    expect(world.writes, 1);
    expect(log.entries, [
      'dns.update w1/c1/dns/record-1',
      'accepted',
      'confirmed',
    ]);
  });

  final blockers = <ActionRefusal, void Function()>{
    ActionRefusal.locked: () => world.isLocked = true,
    ActionRefusal.readOnly: () => world.isReadOnly = true,
    ActionRefusal.notMember: () => world.member = false,
    ActionRefusal.notAllowed: () => world.allowed = {Capability.readDns},
    ActionRefusal.contextChanged: () => scope.cancel(),
  };
  for (final MapEntry(key: reason, value: block) in blockers.entries) {
    test('${reason.name} blocks the review and the write', () async {
      final intent = await runner.prepare(request());
      block();
      await expectLater(runner.confirm(intent, world), refused(reason));
      await expectLater(runner.prepare(request()), refused(reason));
      expect(world.writes, 0);
      expect(log.entries, isEmpty);
    });
  }

  for (final (name, change) in <(String, void Function())>[
    ('lock', () => world.isLocked = true),
    ('read-only mode', () => world.isReadOnly = true),
    ('workspace switch', () => scope.cancel()),
  ]) {
    test('$name during the last read still stops the write', () async {
      final intent = await runner.prepare(request());
      world.onRead = change;
      await expectLater(
        runner.confirm(intent, world),
        throwsA(isA<ActionRefused>()),
      );
      expect(world.writes, 0);
    });

    test('$name while the write is prepared still stops it', () async {
      final intent = await runner.prepare(request());
      world.beforeClaim = () async => change();
      await expectLater(
        runner.confirm(intent, world),
        throwsA(isA<ActionRefused>()),
      );
      expect(world.writes, 0);
      expect(log.entries.last, 'failed');
    });
  }

  final edits = <String, void Function()>{
    'the edited field': () => world.fields['content'] = '192.0.2.50',
    'another field': () => world.fields['ttl'] = '300',
    'a new field': () => world.fields['proxied'] = 'true',
    'the identity': () => world.remoteId = 'record-2',
    'the affected projects': () => world.projects = ['Aoyami', 'AR API'],
  };
  for (final MapEntry(key: name, value: edit) in edits.entries) {
    test('scenario I: a change of $name needs a new review', () async {
      final intent = await runner.prepare(request());
      edit();
      await expectLater(
        runner.confirm(intent, world),
        refused(ActionRefusal.conflict),
      );
      expect(world.writes, 0);
    });
  }

  test('scenario F: a double tap sends one write', () async {
    final gate = Completer<void>();
    world.onWrite = () => gate.future;
    final intent = await runner.prepare(request());
    final first = runner.confirm(intent, world);
    final second = runner.confirm(intent, world);
    // Another review of the same target has to wait as well.
    await pumpEventQueue();
    final other = await runner.prepare(request());
    await expectLater(
      runner.confirm(other, world),
      refused(ActionRefusal.busy),
    );
    gate.complete();
    expect(await first, same(await second));
    expect(await runner.confirm(intent, world), same(await first));
    expect(world.writes, 1);
  });

  test('scenario F: a timeout stays unknown until a fresh read', () async {
    world
      ..applies = false
      ..onWrite = () async =>
          throw const ProviderFailure(ProviderErrorKind.timeout);
    final intent = await runner.prepare(request());
    final outcome = await runner.confirm(intent, world);
    expect(outcome.result, ActionResult.unknown);
    expect(await runner.verify(intent, scope), ActionResult.unknown);
    world.fields['content'] = '192.0.2.99';
    expect(await runner.verify(intent, scope), ActionResult.confirmed);
    await runner.confirm(intent, world);
    expect(world.writes, 1);
  });

  test('an unexpected error after sending is unknown, not failed', () async {
    world.onWrite = () async => throw StateError(sentinel);
    final outcome = await runner.confirm(
      await runner.prepare(request()),
      world,
    );
    expect(outcome.result, ActionResult.unknown);
    expect(log.entries.join(), isNot(contains(sentinel)));
  });

  test('a clear rejection is failed', () async {
    world.rejects = true;
    final outcome = await runner.confirm(
      await runner.prepare(request()),
      world,
    );
    expect(outcome.result, ActionResult.failed);
    expect(outcome.error, ProviderErrorKind.conflict);
  });

  test('accepted is not confirmed while the change is not visible', () async {
    world.applies = false;
    final outcome = await runner.confirm(
      await runner.prepare(request()),
      world,
    );
    expect(outcome.result, ActionResult.accepted);
  });

  test('a review expires', () async {
    final intent = await runner.prepare(request());
    clock.time = clock.time.add(const Duration(minutes: 5));
    await expectLater(
      runner.confirm(intent, world),
      refused(ActionRefusal.expired),
    );
    expect(world.writes, 0);
    expect(log.entries.last, 'failed');
  });

  test('risky production changes ask for the name', () async {
    final production = await runner.prepare(
      request(risk: ActionRisk.risky, environment: EnvironmentKind.production),
    );
    final preview = await runner.prepare(
      request(risk: ActionRisk.risky, environment: EnvironmentKind.preview),
    );
    final delete = await runner.prepare(request(risk: ActionRisk.destructive));
    expect([production, preview, delete].map((i) => i.needsTypedName), [
      true,
      false,
      true,
    ]);
    await expectLater(
      runner.confirm(production, world, typedName: 'API'),
      refused(ActionRefusal.nameMismatch),
    );
    expect(world.writes, 0);
    await runner.confirm(production, world, typedName: 'api');
    expect(world.writes, 1);
  });

  test('nothing is sent when it cannot be logged', () async {
    log.broken = true;
    final intent = await runner.prepare(request());
    await expectLater(
      runner.confirm(intent, world),
      refused(ActionRefusal.logUnavailable),
    );
    expect(world.writes, 0);
  });

  test('an unchanged value needs no action', () async {
    await expectLater(
      runner.prepare(request(values: {'ttl': '1'})),
      refused(ActionRefusal.noChange),
    );
  });

  test('scenario H: secrets are named but never shown or logged', () async {
    final intent = await runner.prepare(
      request(values: const {}, secrets: const {'API_URL': sentinel}),
    );
    final change = intent.changes.single;
    expect(change.isSecret, isTrue);
    expect((change.before, change.after), (null, null));
    expect('$intent $change', isNot(contains(sentinel)));
    await runner.confirm(intent, world);
    expect(log.entries.join(), isNot(contains(sentinel)));
  });

  test('a permission works once and only for its provider', () async {
    late ApprovedIntent kept;
    final port = _Port((intent) async {
      kept = intent..claim(providerId: 'cloudflare');
      intent.claim(providerId: 'cloudflare');
      return const ActionReceipt();
    });
    await expectLater(
      runner.confirm(await runner.prepare(request()), port),
      refused(ActionRefusal.notApproved),
    );
    expect(
      () => kept.claim(providerId: 'cloudflare'),
      refused(ActionRefusal.notApproved),
    );
    await expectLater(
      runner.confirm(await runner.prepare(request(provider: 'vercel')), world),
      refused(ActionRefusal.notApproved),
    );
    expect(world.writes, 0);
  });

  test('capabilities only shrink', () {
    const provider = Capabilities({Capability.readDns, Capability.writeDns});
    const token = Capabilities(
      {Capability.readDns, Capability.redeploy},
      limits: {Capability.writeDns: CapabilityLimit.permission},
    );
    final both = provider.intersect(token);
    expect(both.allowed, {Capability.readDns});
    expect(both.limitOf(Capability.writeDns), CapabilityLimit.permission);
    expect(both.limitOf(Capability.readDns), isNull);
    expect(provider.readOnly.allowed, {Capability.readDns});
    expect(
      provider.readOnly.limitOf(Capability.writeDns),
      CapabilityLimit.readOnly,
    );
  });

  group('refresh', () {
    test('scenario B: a late answer of the old workspace is dropped', () async {
      final coordinator = RefreshCoordinator();
      final slow = Completer<String>();
      final stored = <String>[];
      final old = coordinator.run(
        'projects',
        load: (_) => slow.future,
        commit: stored.add,
      );
      final current = await coordinator.run(
        'projects',
        load: (_) async => 'Personal',
        commit: stored.add,
      );
      slow.complete('AR Projects');
      expect((await old, current), (false, true));
      expect(stored, ['Personal']);
    });

    test('a late failure is dropped, a current one is not', () async {
      final coordinator = RefreshCoordinator();
      final slow = Completer<int>();
      final old = coordinator.run(
        'a',
        load: (_) => slow.future,
        commit: (_) {},
      );
      coordinator.cancelAll();
      slow.completeError(const ProviderFailure(ProviderErrorKind.offline));
      expect(await old, isFalse);
      await expectLater(
        coordinator.run<int>(
          'a',
          load: (_) async =>
              throw const ProviderFailure(ProviderErrorKind.offline),
          commit: (_) {},
        ),
        throwsA(isA<ProviderFailure>()),
      );
    });
  });
}

class _Port implements MutationPort {
  _Port(this._execute);

  final Future<ActionReceipt> Function(ApprovedIntent) _execute;

  @override
  Future<ActionReceipt> execute(ApprovedIntent intent) => _execute(intent);
}
