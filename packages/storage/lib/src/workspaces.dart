import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/failures.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:drift/drift.dart';

class WorkspaceRepository {
  WorkspaceRepository(this._db, this._clock, {this._newId = randomId});

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _newId;

  SimpleSelectStatement<$WorkspacesTable, WorkspaceRow> get _ordered =>
      _db.select(_db.workspaces)..orderBy([
        (w) => OrderingTerm(expression: w.sortOrder),
        (w) => OrderingTerm(expression: w.id),
      ]);

  Stream<List<Workspace>> watchAll() =>
      _ordered.map((row) => row.toEntity()).watch();

  Future<List<Workspace>> all() => _ordered.map((row) => row.toEntity()).get();

  Future<Workspace> create(String name) => _db.transaction(() async {
    final valid = validName(name, max: 60);
    await _ensureFree(valid);
    final last = _db.workspaces.sortOrder.max();
    final order = await (_db.selectOnly(
      _db.workspaces,
    )..addColumns([last])).map((row) => row.read(last)).getSingle();
    final row = await _db
        .into(_db.workspaces)
        .insertReturning(
          WorkspacesCompanion.insert(
            id: _newId(),
            name: valid,
            createdAt: _clock.now(),
            sortOrder: (order ?? -1) + 1,
          ),
        );
    return row.toEntity();
  });

  Future<void> rename(WorkspaceId id, String name) => _db.transaction(() async {
    final valid = validName(name, max: 60);
    await _ensureFree(valid, except: id);
    final changed =
        await (_db.update(_db.workspaces)..where((w) => w.id.equals(id.value)))
            .write(WorkspacesCompanion(name: Value(valid)));
    if (changed == 0) throw const StorageFailure(StorageError.notFound);
  });

  /// Deletes only local data. Nothing is sent to a provider.
  Future<void> delete(WorkspaceId id) async {
    final deleted = await (_db.delete(
      _db.workspaces,
    )..where((w) => w.id.equals(id.value))).go();
    if (deleted == 0) throw const StorageFailure(StorageError.notFound);
  }

  Future<void> _ensureFree(String name, {WorkspaceId? except}) async {
    for (final workspace in await all()) {
      if (workspace.id != except &&
          workspace.name.toLowerCase() == name.toLowerCase()) {
        throw const StorageFailure(StorageError.nameTaken);
      }
    }
  }
}
