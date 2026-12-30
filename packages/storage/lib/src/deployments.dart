import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/activity_repository.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:drift/drift.dart';

/// A build as reported by a provider.
final class SyncedBuild {
  const SyncedBuild({
    required this.remoteId,
    required this.environment,
    required this.status,
    required this.startedAt,
    this.isLive = false,
    this.name,
    this.ref,
    this.sha,
    this.message,
    this.duration,
  });

  final String remoteId;

  /// Null for a run of a repository: it belongs to the code and to no
  /// environment.
  final EnvironmentKind? environment;
  final RemoteStatus status;
  final DateTime startedAt;
  final bool isLive;
  final String? name;
  final String? ref;
  final String? sha;
  final String? message;
  final Duration? duration;
}

class DeploymentRepository {
  DeploymentRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// Stores the newest page of builds of [resource]. Builds that are missing
  /// in [builds] stay, because a page never proves that one is gone.
  ///
  /// The newest build of each linked environment gets an activity entry, and so
  /// does the newest run of each workflow.
  Future<void> sync(
    ResourceId resource, {
    required String provider,
    required List<SyncedBuild> builds,
  }) => _db.transaction(() async {
    final linked =
        await (_db.select(_db.environments).join([
                innerJoin(
                  _db.bindings,
                  _db.bindings.environmentId.equalsExp(_db.environments.id),
                ),
                innerJoin(
                  _db.projects,
                  _db.projects.id.equalsExp(_db.environments.projectId),
                ),
              ])
              ..where(_db.bindings.resourceId.equals(resource.value))
              ..orderBy([OrderingTerm(expression: _db.environments.id)]))
            .map(
              (row) => (
                row.readTable(_db.environments),
                row.readTable(_db.projects),
              ),
            )
            .get();

    final runs = [
      for (final build in builds)
        if (build.environment == null) build,
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    for (final run in runs) {
      await _save(resource, run, null);
    }
    final newest = <String?, SyncedBuild>{};
    for (final run in runs) {
      if (run.sha == runs.first.sha) newest.putIfAbsent(run.name, () => run);
    }
    for (final run in newest.values) {
      for (final (environment, project) in linked) {
        await _record(run, provider, environment, project);
      }
    }

    for (final kind in {for (final build in builds) ?build.environment}) {
      final targets = [
        for (final (environment, project) in linked)
          if (environment.kind == kind.name) (environment, project),
      ];
      // Nobody uses this environment here.
      if (targets.isEmpty) continue;
      final own = [
        for (final build in builds)
          if (build.environment == kind) build,
      ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));

      if (own.any((build) => build.isLive)) {
        await (_db.update(_db.deployments)..where(
              (d) =>
                  d.resourceId.equals(resource.value) &
                  d.environmentId.isIn([for (final (e, _) in targets) e.id]),
            ))
            .write(const DeploymentsCompanion(isLive: Value(false)));
      }
      for (final build in own) {
        // Other projects with the same resource find it by kind.
        await _save(resource, build, targets.first.$1.id);
      }
      for (final (environment, project) in targets) {
        await _record(own.first, provider, environment, project);
      }
    }
  });

  Future<void> _save(
    ResourceId resource,
    SyncedBuild build,
    String? environment,
  ) => _db
      .into(_db.deployments)
      .insertOnConflictUpdate(
        DeploymentsCompanion.insert(
          resourceId: resource.value,
          remoteId: build.remoteId,
          environmentId: Value(environment),
          name: Value(build.name),
          ref: Value(build.ref),
          sha: Value(build.sha),
          message: Value(build.message),
          state: build.status.name,
          isLive: Value(build.isLive),
          startedAt: build.startedAt,
          durationMs: Value(build.duration?.inMilliseconds),
        ),
      );

  Future<void> _record(
    SyncedBuild build,
    String provider,
    EnvironmentRow environment,
    ProjectRow project,
  ) async {
    final isRun = build.environment == null;
    final (kind, text) = switch (build.status) {
      RemoteStatus.passed => (ActivityKind.passed, 'CI passed'),
      RemoteStatus.building when isRun => (ActivityKind.building, 'CI started'),
      RemoteStatus.failed when isRun => (ActivityKind.failed, 'CI failed'),
      RemoteStatus.canceled when isRun => (
        ActivityKind.canceled,
        'CI canceled',
      ),
      RemoteStatus.ready => (ActivityKind.deployed, 'deployed'),
      RemoteStatus.building => (ActivityKind.building, 'build started'),
      RemoteStatus.failed => (ActivityKind.failed, 'build failed'),
      RemoteStatus.canceled => (ActivityKind.canceled, 'build canceled'),
      RemoteStatus.unknown => (null, ''),
    };
    if (kind == null) return;
    await ActivityRepository(_db, _clock).record(
      WorkspaceId(project.workspaceId),
      ActivityEvent(
        key: 'build/${environment.id}/${build.remoteId}/${build.status.name}',
        time: build.startedAt,
        kind: kind,
        title: '${project.name} $text',
        subtitle: [
          isRun ? build.name : environment.name,
          ?build.sha,
        ].nonNulls.join(' • '),
        provider: provider,
        projectId: ProjectId(project.id),
        environmentId: EnvironmentId(environment.id),
        deploymentId: build.remoteId,
      ),
    );
  }
}
