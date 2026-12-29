import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/failures.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:drift/drift.dart';

/// A resource as reported by a provider.
class RemoteResource {
  const RemoteResource({
    required this.kind,
    required this.remoteId,
    required this.safeName,
  });

  final String kind;
  final String remoteId;
  final String safeName;
}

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

  /// Every project that uses [resource], for warnings before shared actions.
  Future<List<Project>> projectsUsing(ResourceId resource) =>
      projectsWhere(_db, _db.resources.id.equals(resource.value));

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
