import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/failures.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:drift/drift.dart';

/// Lowercase letters, digits and dashes. Never empty.
String slugify(String name) {
  final slug = name
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.isEmpty ? 'project' : slug;
}

class NewEnvironment {
  const NewEnvironment(this.name, this.kind);

  static const production = NewEnvironment(
    'Production',
    EnvironmentKind.production,
  );

  final String name;
  final EnvironmentKind kind;
}

class ProjectRepository {
  ProjectRepository(this._db, this._clock, {this._newId = randomId});

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _newId;

  Stream<List<Project>> watchIn(
    WorkspaceId workspace, {
    bool archived = false,
  }) =>
      (_db.select(_db.projects)
            ..where(
              (p) =>
                  p.workspaceId.equals(workspace.value) &
                  (archived ? p.archivedAt.isNotNull() : p.archivedAt.isNull()),
            )
            ..orderBy([
              (p) => OrderingTerm(expression: p.sortOrder),
              (p) => OrderingTerm(expression: p.id),
            ]))
          .map((row) => row.toEntity())
          .watch();

  Future<List<Environment>> environmentsOf(ProjectId id) =>
      (_db.select(_db.environments)
            ..where((e) => e.projectId.equals(id.value))
            ..orderBy([(e) => OrderingTerm(expression: e.sortOrder)]))
          .map((row) => row.toEntity())
          .get();

  /// Creates the project and its environments together. The first environment
  /// becomes the default.
  Future<Project> create(
    WorkspaceId workspace, {
    required String name,
    required String iconKey,
    required int color,
    String? domain,
    List<NewEnvironment> environments = const [NewEnvironment.production],
  }) => _db.transaction(() async {
    final valid = validName(name, max: 80);
    final owner = await (_db.select(
      _db.workspaces,
    )..where((w) => w.id.equals(workspace.value))).getSingleOrNull();
    if (owner == null) throw const StorageFailure(StorageError.notFound);

    final siblings = await (_db.select(
      _db.projects,
    )..where((p) => p.workspaceId.equals(workspace.value))).get();
    final slugs = {for (final p in siblings) p.slug};
    final base = slugify(valid);
    var slug = base;
    for (var n = 2; slugs.contains(slug); n++) {
      slug = '$base-$n';
    }

    final id = _newId();
    await _db
        .into(_db.projects)
        .insert(
          ProjectsCompanion.insert(
            id: id,
            workspaceId: workspace.value,
            slug: slug,
            name: valid,
            iconKey: iconKey,
            color: color,
            domain: Value(domain),
            sortOrder:
                siblings.fold(-1, (m, p) => p.sortOrder > m ? p.sortOrder : m) +
                1,
          ),
        );
    EnvironmentId? first;
    for (final environment in environments) {
      final added = await addEnvironment(ProjectId(id), environment);
      first ??= added.id;
    }
    if (first != null) await setDefaultEnvironment(ProjectId(id), first);
    return (await _row(ProjectId(id))).toEntity();
  });

  Future<Environment> addEnvironment(
    ProjectId project,
    NewEnvironment environment,
  ) => _db.transaction(() async {
    final valid = validName(environment.name, max: 60);
    await _row(project);
    final existing = await environmentsOf(project);
    if (existing.any((e) => e.name.toLowerCase() == valid.toLowerCase())) {
      throw const StorageFailure(StorageError.nameTaken);
    }
    final row = await _db
        .into(_db.environments)
        .insertReturning(
          EnvironmentsCompanion.insert(
            id: _newId(),
            projectId: project.value,
            name: valid,
            kind: environment.kind.name,
            sortOrder: await _nextOrder(project),
          ),
        );
    return row.toEntity();
  });

  /// Not the count: a deleted environment leaves a gap.
  Future<int> _nextOrder(ProjectId project) async {
    final last = _db.environments.sortOrder.max();
    final order =
        await (_db.selectOnly(_db.environments)
              ..addColumns([last])
              ..where(_db.environments.projectId.equals(project.value)))
            .map((row) => row.read(last))
            .getSingle();
    return (order ?? -1) + 1;
  }

  /// Rejects an environment that belongs to another project.
  Future<void> setDefaultEnvironment(
    ProjectId project,
    EnvironmentId environment,
  ) => _db.transaction(() async {
    final owned = await environmentsOf(project);
    if (!owned.any((e) => e.id == environment)) {
      throw const StorageFailure(StorageError.notFound);
    }
    await _write(
      project,
      ProjectsCompanion(defaultEnvId: Value(environment.value)),
    );
  });

  Future<void> rename(ProjectId id, String name) =>
      _write(id, ProjectsCompanion(name: Value(validName(name, max: 80))));

  /// Changes what the project looks like here. Nothing is sent anywhere.
  Future<void> update(
    ProjectId id, {
    required String name,
    required String? domain,
    required String iconKey,
    required int color,
  }) => _write(
    id,
    ProjectsCompanion(
      name: Value(validName(name, max: 80)),
      domain: Value(domain),
      iconKey: Value(iconKey),
      color: Value(color),
    ),
  );

  Future<void> renameEnvironment(EnvironmentId id, String name) =>
      _db.transaction(() async {
        final valid = validName(name, max: 60);
        final siblings = await _siblings(id);
        if (siblings.any(
          (e) => e.id != id && e.name.toLowerCase() == valid.toLowerCase(),
        )) {
          throw const StorageFailure(StorageError.nameTaken);
        }
        await (_db.update(_db.environments)
              ..where((e) => e.id.equals(id.value)))
            .write(EnvironmentsCompanion(name: Value(valid)));
      });

  /// Removes the environment and its links, not the linked resources. The
  /// last one has to stay. When it was the default, the first one left takes
  /// over.
  Future<void> deleteEnvironment(EnvironmentId id) => _db.transaction(() async {
    final siblings = await _siblings(id);
    if (siblings.length == 1) {
      throw const StorageFailure(StorageError.inUse);
    }
    final project = siblings.first.projectId;
    final wasDefault = (await _row(project)).defaultEnvId == id.value;
    await (_db.delete(
      _db.environments,
    )..where((e) => e.id.equals(id.value))).go();
    if (wasDefault) {
      await setDefaultEnvironment(
        project,
        siblings.firstWhere((e) => e.id != id).id,
      );
    }
  });

  Future<List<Environment>> _siblings(EnvironmentId id) async {
    final row = await (_db.select(
      _db.environments,
    )..where((e) => e.id.equals(id.value))).getSingleOrNull();
    if (row == null) throw const StorageFailure(StorageError.notFound);
    return environmentsOf(ProjectId(row.projectId));
  }

  Future<void> setPinned(ProjectId id, {required bool pinned}) =>
      _write(id, ProjectsCompanion(pinned: Value(pinned)));

  Future<void> archive(ProjectId id) =>
      _write(id, ProjectsCompanion(archivedAt: Value(_clock.now())));

  Future<void> unarchive(ProjectId id) =>
      _write(id, const ProjectsCompanion(archivedAt: Value(null)));

  /// Deletes only local data. Linked resources stay.
  Future<void> delete(ProjectId id) async {
    final deleted = await (_db.delete(
      _db.projects,
    )..where((p) => p.id.equals(id.value))).go();
    if (deleted == 0) throw const StorageFailure(StorageError.notFound);
  }

  Future<ProjectRow> _row(ProjectId id) async =>
      await (_db.select(
        _db.projects,
      )..where((p) => p.id.equals(id.value))).getSingleOrNull() ??
      (throw const StorageFailure(StorageError.notFound));

  Future<void> _write(ProjectId id, ProjectsCompanion change) async {
    final changed = await (_db.update(
      _db.projects,
    )..where((p) => p.id.equals(id.value))).write(change);
    if (changed == 0) throw const StorageFailure(StorageError.notFound);
  }
}
