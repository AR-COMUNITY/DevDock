import 'package:devdock_core/demo.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/activity_repository.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/deployments.dart';
import 'package:drift/drift.dart';

/// Fills an empty database with [data].
///
/// IDs are fixed, so links to demo pages keep working between runs. Demo
/// connections hold no secret and cannot reach a provider.
Future<void> seedDemo(AppDatabase db, DemoData data) =>
    db.transaction(() => _Seeder(db, data).run());

class _Seeder {
  _Seeder(this._db, this._data);

  final AppDatabase _db;
  final DemoData _data;
  late final _clock = FixedClock(_data.now);
  late final _deployments = DeploymentRepository(_db, _clock);
  late final _activity = ActivityRepository(_db, _clock);
  final Set<DemoResource> _seeded = {};

  Future<void> run() async {
    for (final (index, workspace) in _data.workspaces.indexed) {
      final id = 'demo-ws-${index + 1}';
      await _db
          .into(_db.workspaces)
          .insert(
            WorkspacesCompanion.insert(
              id: id,
              name: workspace.name,
              createdAt: _data.now,
              sortOrder: index,
            ),
          );
      if (index == 0) {
        for (final provider in DemoData.providerNames.keys) {
          await _connection(id, provider);
        }
      }
      for (final (order, project) in workspace.projects.indexed) {
        await _project(id, project, order);
      }
    }
    for (final (index, event) in _data.events.indexed) {
      await _activity.record(
        const WorkspaceId('demo-ws-1'),
        ActivityEvent(
          key: 'demo/$index',
          time: event.time,
          kind: event.isAlert ? ActivityKind.alert : ActivityKind.change,
          title: event.title,
          subtitle: event.subtitle,
          provider: event.resource.provider,
          projectId: ProjectId('demo-p-${event.project.id}'),
          connectionId: ConnectionId(_connectionId(event.resource)),
          resourceId: ResourceId(_resourceId(event.resource)),
        ),
      );
    }
  }

  static String _connectionId(DemoResource resource) =>
      'demo-c-${resource.provider}';
  static String _resourceId(DemoResource resource) => 'demo-r-${resource.id}';

  Future<void> _connection(String workspace, String provider) async {
    await _db
        .into(_db.connections)
        .insert(
          ConnectionsCompanion.insert(
            id: 'demo-c-$provider',
            provider: provider,
            externalAccountId: 'main',
            label: DemoData.accounts['main']!,
            state: LinkState.connected.name,
          ),
        );
    await _db
        .into(_db.workspaceConnections)
        .insert(
          WorkspaceConnectionsCompanion.insert(
            workspaceId: workspace,
            connectionId: 'demo-c-$provider',
          ),
        );
  }

  Future<void> _project(
    String workspace,
    DemoProject project,
    int order,
  ) async {
    final id = 'demo-p-${project.id}';
    await _db
        .into(_db.projects)
        .insert(
          ProjectsCompanion.insert(
            id: id,
            workspaceId: workspace,
            slug: project.id,
            name: project.name,
            iconKey: project.icon,
            color: project.color,
            domain: Value(project.domain),
            pinned: Value(project.isPinned),
            sortOrder: order,
          ),
        );
    for (final (order, MapEntry(key: kind, value: name))
        in DemoData.environmentNames.entries.indexed) {
      final prefix = switch (kind) {
        EnvironmentKind.preview => 'preview',
        EnvironmentKind.staging => 'staging',
        EnvironmentKind.development => 'dev',
        _ => null,
      };
      await _db
          .into(_db.environments)
          .insert(
            EnvironmentsCompanion.insert(
              id: '$id-${kind.name}',
              projectId: id,
              name: name,
              kind: kind.name,
              remoteRef: Value(
                prefix == null || project.domain == null
                    ? null
                    : '$prefix.${project.domain}',
              ),
              sortOrder: order,
            ),
          );
    }
    await (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(
      ProjectsCompanion(defaultEnvId: Value('$id-production')),
    );
    for (final link in project.links) {
      await _link(id, link);
    }
  }

  Future<void> _link(String project, DemoLink link) async {
    final resource = link.resource;
    final id = _resourceId(resource);
    if (_seeded.add(resource)) {
      await _db
          .into(_db.resources)
          .insert(
            ResourcesCompanion.insert(
              id: id,
              connectionId: _connectionId(resource),
              kind: resource.kind,
              remoteId: resource.id,
              safeName: resource.name,
              fetchedAt: _data.now,
            ),
          );
    }
    for (final environment in link.environments) {
      await _db
          .into(_db.bindings)
          .insert(
            BindingsCompanion.insert(
              environmentId: '$project-${environment.name}',
              resourceId: id,
              role: link.role,
            ),
          );
    }
    await _deployments.sync(
      ResourceId(id),
      provider: resource.provider,
      builds: [
        for (final build in resource.builds)
          SyncedBuild(
            remoteId: build.id,
            environment: build.environment,
            status: build.status,
            startedAt: build.startedAt,
            isLive: build.isLive,
            ref: build.ref,
            sha: build.sha,
            message: build.message,
            duration: build.duration,
          ),
      ],
    );
  }
}
