import 'package:devdock_core/src/capability.dart';
import 'package:devdock_core/src/clock.dart';
import 'package:devdock_core/src/entities.dart';
import 'package:devdock_core/src/ids.dart';
import 'package:devdock_core/src/provider_failure.dart';
import 'package:devdock_core/src/request_scope.dart';

enum ActionRisk {
  normal,

  /// Asks for the target name when it is in production.
  risky,

  /// Always asks for the target name.
  destructive,
}

final class ActionOperation {
  const ActionOperation(
    this.id, {
    required this.capability,
    this.risk = ActionRisk.normal,
  });

  /// Stable name for the action log, for example `dns.update`.
  final String id;
  final Capability capability;
  final ActionRisk risk;
}

final class ActionTarget {
  const ActionTarget({
    required this.providerId,
    required this.connectionId,
    required this.workspaceId,
    required this.kind,
    required this.remoteId,
    required this.name,
    this.scopeId = '',
    this.projectId,
    this.environmentId,
    this.environmentKind,
    this.parentKind,
    this.parentId,
  });

  final String providerId;
  final ConnectionId connectionId;
  final String scopeId;
  final WorkspaceId workspaceId;
  final ProjectId? projectId;
  final EnvironmentId? environmentId;
  final EnvironmentKind? environmentKind;
  final String kind;
  final String remoteId;

  /// The linked resource that holds the target, such as the zone of a DNS
  /// record. Null when the target is linked itself.
  final String? parentKind;
  final String? parentId;

  /// What the person types to confirm. Never a secret.
  final String name;

  /// Identifies the target in the action log. Holds only IDs.
  String get key => [
    workspaceId.value,
    connectionId.value,
    ?parentId,
    kind,
    remoteId,
  ].join('/');
}

/// What the person asked for.
final class ActionRequest {
  const ActionRequest({
    required this.operation,
    required this.target,
    required this.scope,
    this.values = const {},
    this.secretValues = const {},
  });

  final ActionOperation operation;
  final ActionTarget target;

  /// Ends when the person leaves the workspace or the app locks.
  final RequestScope scope;

  /// New field values, shown in the review.
  final Map<String, String> values;

  /// New field values that the review only mentions by name.
  final Map<String, String> secretValues;
}

final class FieldChange {
  const FieldChange(this.field, {this.before, this.after}) : isSecret = false;

  const FieldChange.secret(this.field)
    : before = null,
      after = null,
      isSecret = true;

  final String field;
  final String? before;
  final String? after;
  final bool isSecret;
}

/// The target as the provider reports it.
final class RemoteState {
  const RemoteState({required this.remoteId, required this.fields});

  final String remoteId;
  final Map<String, String> fields;

  bool _matches(RemoteState other) =>
      remoteId == other.remoteId &&
      fields.length == other.fields.length &&
      fields.entries.every(
        (e) =>
            other.fields.containsKey(e.key) && other.fields[e.key] == e.value,
      );
}

/// A checked request, ready to be shown. Showing it changes nothing.
final class ActionIntent {
  const ActionIntent._({
    required this.id,
    required this.request,
    required this.changes,
    required this.affectedProjects,
    required this.expiresAt,
    required this._baseline,
  });

  final String id;
  final ActionRequest request;
  final List<FieldChange> changes;

  /// Every known project that uses the target.
  final List<String> affectedProjects;
  final DateTime expiresAt;
  final RemoteState _baseline;

  ActionTarget get target => request.target;

  bool get needsTypedName => switch (request.operation.risk) {
    ActionRisk.normal => false,
    ActionRisk.risky => target.environmentKind == EnvironmentKind.production,
    ActionRisk.destructive => true,
  };
}

/// Permission for exactly one write. Only [ActionRunner] can create it, and
/// the transport refuses to write without it.
final class ApprovedIntent {
  ApprovedIntent._(this._intent, this._check);

  final ActionIntent _intent;

  /// Throws when the write is no longer allowed.
  final void Function() _check;
  bool _open = true;
  bool _notApplied = false;

  String get requestId => _intent.id;
  ActionOperation get operation => _intent.request.operation;
  ActionTarget get target => _intent.target;

  /// All new values, secrets included. For the adapter only.
  Map<String, String> get values => {
    ..._intent.request.values,
    ..._intent.request.secretValues,
  };

  /// Uses up the permission. The transport calls this right before it sends
  /// the write, with nothing asynchronous in between.
  void claim({required String providerId}) {
    if (!_open || target.providerId != providerId) {
      throw const ActionRefused(ActionRefusal.notApproved);
    }
    _check();
    _open = false;
  }

  /// Tells that the claimed write certainly changed nothing: it never reached
  /// the provider, or the provider refused it. Without this, a failure after
  /// [claim] counts as [ActionResult.unknown].
  void markNotApplied() => _notApplied = true;
}

/// The provider took the request. That does not prove the change yet.
final class ActionReceipt {
  const ActionReceipt({this.providerRequestId});

  final String? providerRequestId;
}

/// Writer side of an adapter.
abstract interface class MutationPort {
  Future<ActionReceipt> execute(ApprovedIntent intent);
}

enum ActionRefusal {
  locked,
  readOnly,
  notMember,
  notAllowed,

  /// The person left the workspace, or the app locked in between.
  contextChanged,
  expired,

  /// The target changed since the review. Review again.
  conflict,
  nameMismatch,

  /// Another action on the same target is still running.
  busy,

  /// Nothing would change.
  noChange,
  notApproved,

  /// The action log could not be written, so nothing was sent.
  logUnavailable,
}

/// Nothing was sent to the provider.
final class ActionRefused implements Exception {
  const ActionRefused(this.reason);

  final ActionRefusal reason;

  @override
  String toString() => 'ActionRefused(${reason.name})';
}

enum ActionResult {
  started,

  /// Taken by the provider but not visible yet.
  accepted,

  /// Seen in a fresh read.
  confirmed,
  failed,

  /// Sent, but the outcome is not known. Check, never send again.
  unknown,
}

final class ActionOutcome {
  const ActionOutcome(this.result, {this.error});

  final ActionResult result;
  final ProviderErrorKind? error;
}

/// Local history of actions. Holds no values, names or messages.
abstract interface class ActionLog {
  Future<void> started({
    required String requestId,
    required String target,
    required String operation,
    required DateTime time,
  });

  Future<void> finished(
    String requestId,
    ActionResult result, {
    String? providerRequestId,
  });
}

/// Current conditions. Asked again right before a write.
abstract interface class ActionConditions {
  bool get isLocked;
  bool get isReadOnly;

  /// Whether the target still belongs to its workspace and environment.
  Future<bool> isMember(ActionTarget target);
  Future<Capabilities> capabilities(ActionTarget target, RequestScope scope);

  /// Reads from the provider, never from a cache. This also proves that the
  /// device is online.
  Future<RemoteState> read(ActionTarget target, RequestScope scope);
  Future<List<String>> affectedProjects(ActionTarget target);
}

/// The only way to change something at a provider: prepare, review, confirm.
class ActionRunner {
  ActionRunner({
    required this._conditions,
    required this._log,
    required this._clock,
    this._newId = randomId,
    this.validity = const Duration(minutes: 5),
  });

  final ActionConditions _conditions;
  final ActionLog _log;
  final Clock _clock;
  final IdGenerator _newId;

  /// How long a review can be confirmed.
  final Duration validity;

  /// By intent, so a double tap gets the first answer instead of a second
  /// write.
  final Map<String, Future<ActionOutcome>> _runs = {};
  final Set<String> _busyTargets = {};

  /// Checks everything and reads the target. Sends no write.
  Future<ActionIntent> prepare(ActionRequest request) async {
    final (state, affected) = await _check(request);
    final changes = [
      for (final MapEntry(:key, :value) in request.values.entries)
        if (state.fields[key] != value)
          FieldChange(key, before: state.fields[key], after: value),
      for (final field in request.secretValues.keys) FieldChange.secret(field),
    ];
    if (request.values.isNotEmpty && changes.isEmpty) {
      throw const ActionRefused(ActionRefusal.noChange);
    }
    return ActionIntent._(
      id: _newId(),
      request: request,
      changes: List.unmodifiable(changes),
      affectedProjects: List.unmodifiable(affected),
      expiresAt: _clock.now().add(validity),
      baseline: state,
    );
  }

  /// Call only after the person confirmed [intent].
  ///
  /// Throws [ActionRefused] or a [ProviderFailure] when nothing was sent.
  /// Everything after sending is an [ActionOutcome].
  Future<ActionOutcome> confirm(
    ActionIntent intent,
    MutationPort port, {
    String typedName = '',
  }) {
    final running = _runs[intent.id];
    if (running != null) return running;
    final run = _runs[intent.id] = _run(intent, port, typedName);
    // A refusal sent nothing, so the same review may be tried again.
    run
        .then<void>(
          (_) {},
          onError: (_) {
            _runs.remove(intent.id);
          },
        )
        .ignore();
    return run;
  }

  /// Looks for the change with a fresh read, for example after
  /// [ActionResult.unknown]. Sends no write.
  Future<ActionResult> verify(ActionIntent intent, RequestScope scope) async {
    final wanted = intent.request.values;
    if (wanted.isEmpty) return ActionResult.unknown;
    final state = await _conditions.read(intent.target, scope);
    final done =
        state.remoteId == intent.target.remoteId &&
        wanted.entries.every((e) => state.fields[e.key] == e.value);
    if (!done) return ActionResult.unknown;
    await _finish(intent.id, ActionResult.confirmed);
    return ActionResult.confirmed;
  }

  Future<ActionOutcome> _run(
    ActionIntent intent,
    MutationPort port,
    String typedName,
  ) async {
    final target = intent.target;
    if (intent.needsTypedName && typedName != target.name) {
      throw const ActionRefused(ActionRefusal.nameMismatch);
    }
    if (!_busyTargets.add(target.key)) {
      throw const ActionRefused(ActionRefusal.busy);
    }
    try {
      final (state, affected) = await _check(intent.request);
      if (!state._matches(intent._baseline) ||
          !_sameSet(affected, intent.affectedProjects)) {
        throw const ActionRefused(ActionRefusal.conflict);
      }
      try {
        await _log.started(
          requestId: intent.id,
          target: target.key,
          operation: intent.request.operation.id,
          time: _clock.now(),
        );
      } on Exception {
        throw const ActionRefused(ActionRefusal.logUnavailable);
      }
      return await _send(intent, port);
    } finally {
      _busyTargets.remove(target.key);
    }
  }

  Future<ActionOutcome> _send(ActionIntent intent, MutationPort port) async {
    final approved = ApprovedIntent._(intent, () => _checkSend(intent));
    try {
      final receipt = await port.execute(approved);
      await _finish(
        intent.id,
        ActionResult.accepted,
        providerRequestId: receipt.providerRequestId,
      );
    } on ActionRefused {
      await _finish(intent.id, ActionResult.failed);
      rethrow;
    } catch (e) {
      final sent = !approved._open;
      final result = sent && !approved._notApplied
          ? ActionResult.unknown
          : ActionResult.failed;
      approved._open = false;
      await _finish(intent.id, result);
      return ActionOutcome(
        result,
        error: e is ProviderFailure
            ? e.kind
            : ProviderErrorKind.invalidResponse,
      );
    }
    try {
      final seen = await verify(intent, intent.request.scope);
      if (seen == ActionResult.confirmed) {
        return const ActionOutcome(ActionResult.confirmed);
      }
    } on Exception {
      // The write was accepted; a failed read does not change that.
    }
    return const ActionOutcome(ActionResult.accepted);
  }

  /// The write already happened, so a failing log must not hide its outcome.
  /// The entry then stays "started", which a restart turns into "unknown".
  Future<void> _finish(
    String id,
    ActionResult result, {
    String? providerRequestId,
  }) async {
    try {
      await _log.finished(id, result, providerRequestId: providerRequestId);
    } on Exception {
      return;
    }
  }

  Future<(RemoteState, List<String>)> _check(ActionRequest request) async {
    final target = request.target;
    _checkLocal(request);
    if (!await _conditions.isMember(target)) {
      throw const ActionRefused(ActionRefusal.notMember);
    }
    final capabilities = await _conditions.capabilities(target, request.scope);
    if (!capabilities.has(request.operation.capability)) {
      throw const ActionRefused(ActionRefusal.notAllowed);
    }
    final state = await _conditions.read(target, request.scope);
    if (state.remoteId != target.remoteId) {
      throw const ActionRefused(ActionRefusal.conflict);
    }
    final affected = await _conditions.affectedProjects(target);
    _checkLocal(request);
    return (state, affected);
  }

  void _checkSend(ActionIntent intent) {
    _checkLocal(intent.request);
    if (!_clock.now().isBefore(intent.expiresAt)) {
      throw const ActionRefused(ActionRefusal.expired);
    }
  }

  void _checkLocal(ActionRequest request) {
    final reason = _conditions.isLocked
        ? ActionRefusal.locked
        : _conditions.isReadOnly
        ? ActionRefusal.readOnly
        : !request.scope.isActive
        ? ActionRefusal.contextChanged
        : null;
    if (reason != null) throw ActionRefused(reason);
  }
}

bool _sameSet(List<String> a, List<String> b) =>
    a.length == b.length && a.toSet().containsAll(b);
