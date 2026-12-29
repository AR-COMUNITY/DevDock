import 'dart:convert';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/projects.dart';
import 'package:drift/drift.dart';

/// The fixed time of the demo, from the same file as its data.
DateTime demoTime(String fixture) => DateTime.parse(
  (jsonDecode(fixture) as Map<String, Object?>)['clock']! as String,
).toUtc();

/// Fills an empty database with the demo data in [fixture].
///
/// IDs are fixed, so links to demo pages keep working between runs. Demo
/// connections hold no secret and cannot reach a provider.
Future<void> seedDemo(AppDatabase db, String fixture) =>
    db.transaction(() => _Seeder(db, _Fixture(fixture)).run());

class _Fixture {
  _Fixture(String source)
    : json = jsonDecode(source) as Map<String, Object?>,
      now = demoTime(source);

  final Map<String, Object?> json;
  final DateTime now;

  List<Map<String, Object?>> get projects =>
      (json['projects']! as List<Object?>).cast();
  List<String> get environments =>
      (json['environments']! as List<Object?>).cast();
  Map<String, Object?> get others =>
      json['otherWorkspaces']! as Map<String, Object?>;
  Map<String, Object?> details(String project) =>
      json[project] as Map<String, Object?>? ?? const {};
  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
}

class _Seeder {
  _Seeder(this._db, this._fixture);

  static const _neutral = 0xFFB4B4B8;

  final AppDatabase _db;
  final _Fixture _fixture;
  int _workspaces = 0;

  Future<void> run() async {
    final main = await _workspace(_fixture.json['workspace']! as String);
    for (final (order, project) in _fixture.projects.indexed) {
      await _project(main, project, order);
    }
    for (final MapEntry(:key, :value) in _fixture.others.entries) {
      final workspace = await _workspace(key);
      for (final (order, name) in (value! as List<Object?>).indexed) {
        await _bareProject(workspace, name! as String, order);
      }
    }
  }

  Future<String> _workspace(String name) async {
    final id = 'demo-ws-${++_workspaces}';
    await _db
        .into(_db.workspaces)
        .insert(
          WorkspacesCompanion.insert(
            id: id,
            name: name,
            createdAt: _fixture.now,
            sortOrder: _workspaces - 1,
          ),
        );
    return id;
  }

  Future<void> _bareProject(String workspace, String name, int order) async {
    final id = 'demo-p-${slugify(name)}';
    await _insertProject(
      ProjectsCompanion.insert(
        id: id,
        workspaceId: workspace,
        slug: slugify(name),
        name: name,
        iconKey: name[0],
        color: _neutral,
        sortOrder: order,
      ),
    );
  }

  Future<void> _project(
    String workspace,
    Map<String, Object?> project,
    int order,
  ) async {
    final key = project['id']! as String;
    final hex = (project['color']! as String).substring(1);
    final environment = await _insertProject(
      ProjectsCompanion.insert(
        id: 'demo-p-$key',
        workspaceId: workspace,
        slug: key,
        name: project['name']! as String,
        iconKey: project['icon']! as String,
        color: 0xFF000000 | int.parse(hex, radix: 16),
        domain: Value(project['domain'] as String?),
        sortOrder: order,
      ),
    );

    final host = project['provider']! as String;
    final linked = _fixture.details(key)['resources'] as List<Object?>?;
    final resources = <String, String>{
      for (final provider in {'GitHub', host, ...?linked?.cast<String>()})
        provider: await _resource(
          workspace,
          provider,
          provider == 'GitHub' ? project['repository']! as String : key,
          environment,
        ),
    };
    await _deployments(project, resources[host]!, environment);
  }

  /// Adds the project with its environments and returns the default one.
  Future<String> _insertProject(ProjectsCompanion project) async {
    await _db.into(_db.projects).insert(project);
    final ids = <String>[];
    for (final (order, name) in _fixture.environments.indexed) {
      final kind = name.toLowerCase();
      ids.add('${project.id.value}-$kind');
      await _db
          .into(_db.environments)
          .insert(
            EnvironmentsCompanion.insert(
              id: ids.last,
              projectId: project.id.value,
              name: name,
              kind: EnvironmentKind.values.byName(kind).name,
              sortOrder: order,
            ),
          );
    }
    await (_db.update(_db.projects)
          ..where((p) => p.id.equals(project.id.value)))
        .write(ProjectsCompanion(defaultEnvId: Value(ids.first)));
    return ids.first;
  }

  Future<String> _resource(
    String workspace,
    String provider,
    String remoteId,
    String environment,
  ) async {
    final connection = 'demo-c-${provider.toLowerCase()}';
    await _db
        .into(_db.connections)
        .insert(
          ConnectionsCompanion.insert(
            id: connection,
            provider: provider.toLowerCase(),
            externalAccountId: 'demo',
            label: provider,
            state: LinkState.connected.name,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await _db
        .into(_db.workspaceConnections)
        .insert(
          WorkspaceConnectionsCompanion.insert(
            workspaceId: workspace,
            connectionId: connection,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    final (kind, role) = switch (provider) {
      'GitHub' => ('repository', 'source'),
      'Vercel' => ('project', 'hosting'),
      'Cloudflare' => ('zone', 'dns'),
      'Supabase' => ('database', 'database'),
      _ => ('server', 'server'),
    };
    final id = 'demo-r-${provider.toLowerCase()}-${slugify(remoteId)}';
    await _db
        .into(_db.resources)
        .insert(
          ResourcesCompanion.insert(
            id: id,
            connectionId: connection,
            kind: kind,
            remoteId: remoteId,
            safeName: remoteId,
            fetchedAt: _fixture.now,
          ),
        );
    await _db
        .into(_db.bindings)
        .insert(
          BindingsCompanion.insert(
            environmentId: environment,
            resourceId: id,
            role: role,
          ),
        );
    return id;
  }

  Future<void> _deployments(
    Map<String, Object?> project,
    String resource,
    String environment,
  ) async {
    final details = _fixture.details(project['id']! as String);
    final live = details['live'] as String?;
    final history = (details['history'] as List<Object?>?)
        ?.cast<List<Object?>>();
    final entries =
        history ??
        [
          [live, project['latestStatus'], project['minutesAgo']],
        ];
    for (final (index, [sha, state, minutes]) in entries.indexed) {
      final seconds = index == 0 ? details['durationSeconds'] as int? : null;
      await _db
          .into(_db.deployments)
          .insert(
            DeploymentsCompanion.insert(
              resourceId: resource,
              remoteId: 'demo-$index',
              environmentId: Value(environment),
              ref: Value(project['branch'] as String?),
              sha: Value(sha as String?),
              message: Value(index == 0 ? project['message'] as String? : null),
              state: (state! as String).toLowerCase(),
              isLive: Value(live == null ? state == 'Ready' : sha == live),
              startedAt: _fixture.ago(minutes! as int),
              durationMs: Value(seconds == null ? null : seconds * 1000),
            ),
          );
    }
  }
}
