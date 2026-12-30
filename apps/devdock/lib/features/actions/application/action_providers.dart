import 'package:devdock/app/providers.dart';
import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ends when the workspace is left or the app locks. The shell keeps the one
/// of the open workspace alive.
final requestScopeProvider = Provider.autoDispose
    .family<RequestScope, WorkspaceId>((ref, workspace) {
      ref.watch(lockProvider);
      final scope = RequestScope();
      ref.onDispose(scope.cancel);
      return scope;
    });

/// Refreshes of one workspace, with the same lifetime.
final refreshCoordinatorProvider = Provider.autoDispose
    .family<RefreshCoordinator, WorkspaceId>((ref, workspace) {
      ref.watch(lockProvider);
      final coordinator = RefreshCoordinator();
      ref.onDispose(coordinator.cancelAll);
      return coordinator;
    });

/// The only way for a screen to change something at a provider.
final actionRunnerProvider = Provider<ActionRunner>((ref) {
  final database = ref.watch(databaseProvider);
  final clock = ref.watch(appEnvironmentProvider).idleClock;
  return ActionRunner(
    conditions: _AppConditions(ref, clock),
    log: ActionLogRepository(database, clock),
    clock: clock,
  );
});

class _AppConditions implements ActionConditions {
  _AppConditions(this._ref, this._clock);

  static const _timeout = Duration(minutes: 1);

  final Ref _ref;
  final Clock _clock;

  ResourceRepository get _resources =>
      ResourceRepository(_ref.read(databaseProvider), _clock);

  ProviderAdapter _adapter(ActionTarget target) =>
      _ref.read(appEnvironmentProvider).providers[target.providerId] ??
      (throw const ActionRefused(ActionRefusal.notAllowed));

  RequestContext _context(ActionTarget target, RequestScope scope) =>
      RequestContext(
        session: SessionRef.of(target.connectionId),
        workspaceId: target.workspaceId,
        environmentId: target.environmentId,
        scopeId: target.scopeId,
        scope: scope,
        deadline: _clock.now().add(_timeout),
        fresh: true,
      );

  @override
  bool get isLocked => _ref.read(lockProvider) != AppLockState.unlocked;

  @override
  bool get isReadOnly => _ref.read(settingsProvider).readOnly;

  @override
  Future<bool> isMember(ActionTarget target) =>
      _resources.isValidTarget(target);

  @override
  Future<Capabilities> capabilities(ActionTarget target, RequestScope scope) =>
      _adapter(target).capabilities(_context(target, scope));

  @override
  Future<RemoteState> read(ActionTarget target, RequestScope scope) async {
    final snapshot = await _adapter(target).refresh(
      _context(target, scope),
      ResourceRef(
        kind: target.kind,
        remoteId: target.remoteId,
        parentId: target.parentId,
      ),
    );
    return snapshot.state;
  }

  @override
  Future<List<String>> affectedProjects(ActionTarget target) async => [
    for (final project in await _resources.projectsUsingTarget(target))
      project.name,
  ];
}
