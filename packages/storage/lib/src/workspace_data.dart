import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:drift/drift.dart';

/// A resource as used by one environment.
final class ResourceLink {
  const ResourceLink({
    required this.environmentId,
    required this.role,
    required this.resource,
    required this.connection,
  });

  /// Roles whose resource has builds, in order of preference.
  static const buildRoles = ['hosting', 'source'];

  final EnvironmentId environmentId;
  final String role;
  final Resource resource;
  final Connection connection;

  Binding get binding => Binding(
    environmentId: environmentId,
    resourceId: resource.id,
    role: role,
  );
}

/// What one environment of a project uses and runs.
final class EnvironmentData {
  const EnvironmentData({
    required this.environment,
    required this.links,
    required this.builds,
  });

  final Environment environment;
  final List<ResourceLink> links;

  /// Newest first.
  final List<Deployment> builds;

  /// The newest build. When one commit started several workflows, the one that
  /// needs attention first: a green one must not hide a failed one.
  Deployment? get latest {
    final newest = builds.firstOrNull;
    if (newest?.name == null || newest?.sha == null) return newest;
    final runs = <String?, Deployment>{};
    for (final build in builds) {
      if (build.sha == newest!.sha) runs.putIfAbsent(build.name, () => build);
    }
    for (final status in const [RemoteStatus.failed, RemoteStatus.building]) {
      for (final run in runs.values) {
        if (run.status == status) return run;
      }
    }
    return newest;
  }

  /// What visitors see. Not always the latest build.
  Deployment? get live => builds.where((b) => b.isLive).firstOrNull;

  ResourceLink? linkOf(String role) =>
      links.where((link) => link.role == role).firstOrNull;

  /// Where the builds come from.
  ResourceLink? get buildLink => ResourceLink.buildRoles
      .map(linkOf)
      .firstWhere((link) => link != null, orElse: () => null);
}

final class ProjectData {
  const ProjectData({required this.project, required this.environments});

  final Project project;
  final List<EnvironmentData> environments;

  EnvironmentData? environment(EnvironmentId? id) =>
      environments.where((e) => e.environment.id == id).firstOrNull;

  /// Status and metadata of a project come from here.
  EnvironmentData? get main =>
      environment(project.defaultEnvironmentId) ?? environments.firstOrNull;
}

final class WorkspaceData {
  const WorkspaceData({required this.projects, required this.connections});

  /// In their saved order, archived ones included.
  final List<ProjectData> projects;
  final List<Connection> connections;

  Iterable<ProjectData> get active =>
      projects.where((p) => p.project.archivedAt == null);

  ProjectData? project(ProjectId id) =>
      projects.where((p) => p.project.id == id).firstOrNull;
}

class WorkspaceDataRepository {
  WorkspaceDataRepository(this._db);

  final AppDatabase _db;

  Stream<WorkspaceData> watch(WorkspaceId workspace) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.projects,
          _db.environments,
          _db.bindings,
          _db.resources,
          _db.connections,
          _db.workspaceConnections,
          _db.deployments,
        },
      )
      .watch()
      .asyncMap((_) => read(workspace));

  /// What is saved now. [watch] can be one change behind.
  Future<WorkspaceData> read(WorkspaceId workspace) =>
      _db.transaction(() => _read(workspace));

  /// Active projects per workspace.
  Stream<Map<WorkspaceId, int>> watchProjectCounts() {
    final count = _db.projects.id.count();
    return (_db.selectOnly(_db.projects)
          ..addColumns([_db.projects.workspaceId, count])
          ..where(_db.projects.archivedAt.isNull())
          ..groupBy([_db.projects.workspaceId]))
        .watch()
        .map(
          (rows) => {
            for (final row in rows)
              WorkspaceId(row.read(_db.projects.workspaceId)!): row.read(
                count,
              )!,
          },
        );
  }

  Future<WorkspaceData> _read(WorkspaceId workspace) async {
    final projects =
        await (_db.select(_db.projects)
              ..where((p) => p.workspaceId.equals(workspace.value))
              ..orderBy([
                (p) => OrderingTerm(expression: p.sortOrder),
                (p) => OrderingTerm(expression: p.id),
              ]))
            .get();
    final inWorkspace = _db.projects.workspaceId.equals(workspace.value);
    final ownEnvironments = innerJoin(
      _db.projects,
      _db.projects.id.equalsExp(_db.environments.projectId),
      useColumns: false,
    );

    final environments = <String, List<EnvironmentRow>>{};
    final environmentQuery =
        _db.select(_db.environments).join([ownEnvironments])
          ..where(inWorkspace)
          ..orderBy([OrderingTerm(expression: _db.environments.sortOrder)]);
    for (final row in await environmentQuery.get()) {
      final environment = row.readTable(_db.environments);
      (environments[environment.projectId] ??= []).add(environment);
    }

    final links = <String, List<ResourceLink>>{};
    final linkQuery =
        _db.select(_db.bindings).join([
            innerJoin(
              _db.environments,
              _db.environments.id.equalsExp(_db.bindings.environmentId),
              useColumns: false,
            ),
            ownEnvironments,
            innerJoin(
              _db.resources,
              _db.resources.id.equalsExp(_db.bindings.resourceId),
            ),
            innerJoin(
              _db.connections,
              _db.connections.id.equalsExp(_db.resources.connectionId),
            ),
          ])
          ..where(inWorkspace)
          ..orderBy([OrderingTerm(expression: _db.bindings.rowId)]);
    for (final row in await linkQuery.get()) {
      final binding = row.readTable(_db.bindings);
      (links[binding.environmentId] ??= []).add(
        ResourceLink(
          environmentId: EnvironmentId(binding.environmentId),
          role: binding.role,
          resource: row.readTable(_db.resources).toEntity(),
          connection: row.readTable(_db.connections).toEntity(),
        ),
      );
    }

    // By resource and environment kind, because one build can belong to
    // several projects that share the resource.
    final builds = <(String, String), List<Deployment>>{};
    final resources = {
      for (final all in links.values)
        for (final link in all) link.resource.id.value,
    };
    final buildQuery =
        _db.select(_db.deployments).join([
            leftOuterJoin(
              _db.environments,
              _db.environments.id.equalsExp(_db.deployments.environmentId),
            ),
          ])
          ..where(_db.deployments.resourceId.isIn(resources))
          ..orderBy([
            OrderingTerm.desc(_db.deployments.startedAt),
            OrderingTerm.desc(_db.deployments.remoteId),
          ]);
    for (final row in await buildQuery.get()) {
      final build = row.readTable(_db.deployments);
      final environment = row.readTableOrNull(_db.environments);
      final key = environment == null
          ? (build.resourceId, '')
          : _buildKey(build.resourceId, environment);
      (builds[key] ??= []).add(
        Deployment(
          resourceId: ResourceId(build.resourceId),
          remoteId: build.remoteId,
          status: enumByName(
            RemoteStatus.values,
            build.state,
            RemoteStatus.unknown,
          ),
          isLive: build.isLive,
          startedAt: build.startedAt,
          name: build.name,
          ref: build.ref,
          sha: build.sha,
          message: build.message,
          duration: build.durationMs == null
              ? null
              : Duration(milliseconds: build.durationMs!),
        ),
      );
    }

    final connections =
        await (_db.select(_db.connections).join([
                innerJoin(
                  _db.workspaceConnections,
                  _db.workspaceConnections.connectionId.equalsExp(
                    _db.connections.id,
                  ),
                  useColumns: false,
                ),
              ])
              ..where(
                _db.workspaceConnections.workspaceId.equals(workspace.value),
              )
              ..orderBy([
                OrderingTerm(expression: _db.workspaceConnections.rowId),
              ]))
            .map((row) => row.readTable(_db.connections).toEntity())
            .get();

    EnvironmentData environmentData(EnvironmentRow row) {
      final data = EnvironmentData(
        environment: row.toEntity(),
        links: links[row.id] ?? const [],
        builds: const [],
      );
      final link = data.buildLink;
      final source = link?.resource.id.value ?? '';
      return EnvironmentData(
        environment: data.environment,
        links: data.links,
        builds:
            builds[_buildKey(source, row)] ??
            // Runs of a repository. Builds of an environment that was deleted
            // also have none, and stay hidden.
            (link?.role == 'source' ? builds[(source, '')] : null) ??
            const [],
      );
    }

    return WorkspaceData(
      connections: connections,
      projects: [
        for (final row in projects)
          ProjectData(
            project: row.toEntity(),
            environments: [
              for (final environment
                  in environments[row.id] ?? <EnvironmentRow>[])
                environmentData(environment),
            ],
          ),
      ],
    );
  }

  /// Custom environments have nothing in common, so they match only
  /// themselves.
  static (String, String) _buildKey(String resource, EnvironmentRow row) =>
      (resource, row.kind == EnvironmentKind.custom.name ? row.id : row.kind);
}
