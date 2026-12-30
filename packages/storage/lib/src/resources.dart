import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/failures.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:drift/drift.dart';

class ResourceRepository {
  ResourceRepository(this._db, this._clock, {this._newId = randomId});

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _newId;

  Future<List<Resource>> of(ConnectionId connection) =>
      (_db.select(_db.resources)
            ..where((r) => r.connectionId.equals(connection.value))
            ..orderBy([
              (r) => OrderingTerm(expression: r.kind),
              (r) => OrderingTerm(expression: r.safeName),
            ]))
          .map((row) => row.toEntity())
          .get();

  /// Adds new resources and refreshes known ones, matched by remote ID.
  /// Running it twice changes nothing but the names and fetch time.
  Future<void> upsertAll(
    ConnectionId connection,
    Iterable<RemoteResource> resources,
  ) => _db.transaction(() async {
    for (final resource in resources) {
      await _db
          .into(_db.resources)
          .insert(
            ResourcesCompanion.insert(
              id: _newId(),
              connectionId: connection.value,
              kind: resource.kind,
              remoteId: resource.remoteId,
              safeName: resource.safeName,
              fetchedAt: _clock.now(),
            ),
            onConflict: DoUpdate(
              (_) => ResourcesCompanion(
                safeName: Value(resource.safeName),
                fetchedAt: Value(_clock.now()),
              ),
              target: [
                _db.resources.connectionId,
                _db.resources.kind,
                _db.resources.remoteId,
              ],
            ),
          );
    }
  });

  Future<List<Binding>> bindingsOf(EnvironmentId environment) =>
      (_db.select(_db.bindings)
            ..where((b) => b.environmentId.equals(environment.value)))
          .map(
            (row) => Binding(
              environmentId: EnvironmentId(row.environmentId),
              resourceId: ResourceId(row.resourceId),
              role: row.role,
            ),
          )
          .get();

  /// Links a resource. The connection must belong to the project's workspace.
  Future<void> bind(Binding binding) => _db.transaction(() async {
    final workspace =
        await (_db.select(_db.environments).join([
              innerJoin(
                _db.projects,
                _db.projects.id.equalsExp(_db.environments.projectId),
              ),
            ])..where(_db.environments.id.equals(binding.environmentId.value)))
            .map((row) => row.readTable(_db.projects).workspaceId)
            .getSingleOrNull();
    final resource = await (_db.select(
      _db.resources,
    )..where((r) => r.id.equals(binding.resourceId.value))).getSingleOrNull();
    if (workspace == null || resource == null) {
      throw const StorageFailure(StorageError.notFound);
    }
    final member =
        await (_db.select(_db.workspaceConnections)..where(
              (m) =>
                  m.workspaceId.equals(workspace) &
                  m.connectionId.equals(resource.connectionId),
            ))
            .getSingleOrNull();
    if (member == null) {
      throw const StorageFailure(StorageError.crossWorkspace);
    }
    await _db
        .into(_db.bindings)
        .insert(
          BindingsCompanion.insert(
            environmentId: binding.environmentId.value,
            resourceId: binding.resourceId.value,
            role: binding.role,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  });

  /// Removes only the local link. Other projects keep theirs.
  Future<void> unbind(Binding binding) =>
      (_db.delete(_db.bindings)..where(
            (b) =>
                b.environmentId.equals(binding.environmentId.value) &
                b.resourceId.equals(binding.resourceId.value) &
                b.role.equals(binding.role),
          ))
          .go();

  /// Whether a write to [target] stays inside its workspace: the connection
  /// is connected and shared with it, and the environment, when given, belongs
  /// to it and is linked to that connection.
  Future<bool> isValidTarget(ActionTarget target) async {
    final member =
        await (_db.select(_db.connections).join([
              innerJoin(
                _db.workspaceConnections,
                _db.workspaceConnections.connectionId.equalsExp(
                  _db.connections.id,
                ),
                useColumns: false,
              ),
            ])..where(
              _db.connections.id.equals(target.connectionId.value) &
                  _db.connections.provider.equals(target.providerId) &
                  _db.connections.scopeId.equals(target.scopeId) &
                  _db.connections.state.equals(LinkState.connected.name) &
                  _db.workspaceConnections.workspaceId.equals(
                    target.workspaceId.value,
                  ),
            ))
            .getSingleOrNull();
    if (member == null) return false;

    final project = target.projectId;
    final environment = target.environmentId;
    if (environment == null) {
      // A kind without an ID would skip the name check for production.
      if (target.environmentKind != null) return false;
      if (project == null) return true;
    }
    final linked = await projectsWhere(
      _db,
      _db.resources.connectionId.equals(target.connectionId.value) &
          _db.projects.workspaceId.equals(target.workspaceId.value) &
          (project == null
              ? const Constant(true)
              : _db.projects.id.equals(project.value)) &
          (environment == null
              ? const Constant(true)
              : _db.environments.id.equals(environment.value) &
                    _db.environments.kind.equals(
                      target.environmentKind?.name ?? '',
                    )),
    );
    return linked.isNotEmpty;
  }

  /// Every project that uses the target of a write.
  Future<List<Project>> projectsUsingTarget(ActionTarget target) =>
      projectsWhere(
        _db,
        _db.resources.connectionId.equals(target.connectionId.value) &
            _db.resources.kind.equals(target.parentKind ?? target.kind) &
            _db.resources.remoteId.equals(target.parentId ?? target.remoteId),
      );

  /// Every project that uses [resource], for warnings before shared actions.
  Future<List<Project>> projectsUsing(ResourceId resource) =>
      projectsWhere(_db, _db.resources.id.equals(resource.value));

  /// Every project that uses the same thing at the provider, through any
  /// account that can see it.
  Future<List<Project>> projectsUsingSame(ResourceId id) async {
    final same = await (_db.select(_db.resources).join([
      innerJoin(
        _db.connections,
        _db.connections.id.equalsExp(_db.resources.connectionId),
      ),
    ])..where(_db.resources.id.equals(id.value))).getSingleOrNull();
    if (same == null) return const [];
    final resource = same.readTable(_db.resources);
    final others = _db.selectOnly(_db.connections)
      ..addColumns([_db.connections.id])
      ..where(
        _db.connections.provider.equals(
          same.readTable(_db.connections).provider,
        ),
      );
    return projectsWhere(
      _db,
      _db.resources.kind.equals(resource.kind) &
          _db.resources.remoteId.equals(resource.remoteId) &
          _db.resources.connectionId.isInQuery(others),
    );
  }

  Future<void> delete(ResourceId id) => _db.transaction(() async {
    if ((await projectsUsing(id)).isNotEmpty) {
      throw const StorageFailure(StorageError.inUse);
    }
    await (_db.delete(_db.resources)..where((r) => r.id.equals(id.value))).go();
  });
}

/// Distinct projects linked to resources that match [filter].
Future<List<Project>> projectsWhere(
  AppDatabase db,
  Expression<bool> filter,
) async {
  final query =
      db.select(db.projects).join([
          innerJoin(
            db.environments,
            db.environments.projectId.equalsExp(db.projects.id),
          ),
          innerJoin(
            db.bindings,
            db.bindings.environmentId.equalsExp(db.environments.id),
          ),
          innerJoin(
            db.resources,
            db.resources.id.equalsExp(db.bindings.resourceId),
          ),
        ])
        ..where(filter)
        ..orderBy([OrderingTerm(expression: db.projects.name)]);
  final rows = await query.map((row) => row.readTable(db.projects)).get();
  return {for (final row in rows) row.id: row.toEntity()}.values.toList();
}
