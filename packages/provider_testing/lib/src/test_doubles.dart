import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';

/// Looks like a token but is not one. It may only appear in a request header.
const sentinel = 'devdock_fake_sentinel_3f9a7c';

/// A clock that moves only when told to, or when something sleeps on it.
class TestClock implements Clock {
  DateTime time = DateTime.utc(2026, 12, 30, 3, 25);
  final List<Duration> sleeps = [];

  @override
  DateTime now() => time;

  /// Moves the time instead of waiting.
  Future<void> sleep(Duration duration) async {
    sleeps.add(duration);
    time = time.add(duration);
  }
}

class TestSecrets implements SecretResolver {
  String? secret = sentinel;

  /// What [renew] stores. Null when renewing is not possible.
  String? renewed;
  int renewals = 0;

  @override
  Future<String?> resolve(SessionRef session) async => secret;

  @override
  Future<String?> renew(SessionRef session) async {
    renewals++;
    final next = renewed;
    if (next != null) secret = next;
    return next;
  }
}

class TestActionLog implements ActionLog {
  /// One line per call, with everything that was logged.
  final List<String> lines = [];

  @override
  Future<void> started({
    required String requestId,
    required String target,
    required String operation,
    required DateTime time,
  }) async => lines.add('$requestId $operation $target');

  @override
  Future<void> finished(
    String requestId,
    ActionResult result, {
    String? providerRequestId,
  }) async => lines.add('$requestId ${result.name} $providerRequestId');
}

/// Conditions that a test can change. Reads go to the adapter.
class TestConditions implements ActionConditions {
  TestConditions(this._adapter, this._clock);

  final ProviderAdapter _adapter;
  final Clock _clock;

  @override
  bool isLocked = false;
  @override
  bool isReadOnly = false;
  bool member = true;

  RequestContext _context(ActionTarget target, RequestScope scope) =>
      RequestContext(
        session: SessionRef.of(target.connectionId),
        workspaceId: target.workspaceId,
        scopeId: target.scopeId,
        scope: scope,
        deadline: _clock.now().add(const Duration(minutes: 1)),
        fresh: true,
      );

  @override
  Future<bool> isMember(ActionTarget target) async => member;

  @override
  Future<Capabilities> capabilities(ActionTarget target, RequestScope scope) =>
      _adapter.capabilities(_context(target, scope));

  @override
  Future<RemoteState> read(ActionTarget target, RequestScope scope) async =>
      (await _adapter.refresh(
        _context(target, scope),
        ResourceRef(kind: target.kind, remoteId: target.remoteId),
      )).state;

  @override
  Future<List<String>> affectedProjects(ActionTarget target) async => const [];
}
