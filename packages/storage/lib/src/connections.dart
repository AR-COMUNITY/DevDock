import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/failures.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:devdock_storage/src/resources.dart';
import 'package:devdock_storage/src/snapshots.dart';
import 'package:devdock_storage/src/vault.dart';
import 'package:drift/drift.dart';

class NewConnection {
  const NewConnection({
    required this.provider,
    required this.externalAccountId,
    required this.label,
    this.scopeId = '',
  });

  final String provider;
  final String externalAccountId;
  final String scopeId;
  final String label;
}

/// Keeps connection metadata and vault secrets consistent.
///
/// A secret is written first and referenced second, so a crash can only leave
/// an unreferenced secret behind. [reconcile] removes those.
class ConnectionRepository {
  ConnectionRepository(this._db, this._vault, {this._newId = randomId});

  final AppDatabase _db;
  final SecretVault _vault;
  final IdGenerator _newId;

  Stream<List<Connection>> watchIn(WorkspaceId workspace) =>
      (_db.select(_db.connections).join([
              innerJoin(
                _db.workspaceConnections,
                _db.workspaceConnections.connectionId.equalsExp(
                  _db.connections.id,
                ),
              ),
            ])
            ..where(
              _db.workspaceConnections.workspaceId.equals(workspace.value),
            )
            ..orderBy([
              OrderingTerm(expression: _db.connections.provider),
              OrderingTerm(expression: _db.connections.label),
            ]))
          .map((row) => row.readTable(_db.connections).toEntity())
          .watch();

  static const _vaultUsed = 'vaultUsed';

  /// False on an install that never stored a secret, so start-up does not
  /// open the system keychain for nothing.
  Future<bool> mayHaveSecrets() async =>
      await (_db.select(
        _db.deviceSettings,
      )..where((s) => s.key.equals(_vaultUsed))).getSingleOrNull() !=
      null;

  /// Whether any connection needs the vault to work.
  Future<bool> hasSecrets() async => (await _knownRefs()).isNotEmpty;

  /// Saves a verified connection. An account that is already known is
  /// relinked with the new secret instead of being added twice.
  Future<Connection> connect(
    WorkspaceId workspace,
    NewConnection connection,
    String secret,
  ) async {
    final label = validName(connection.label, max: 80);
    final ref = SecretRef(_newId());
    // Set before the first write, so a crash cannot hide the orphan.
    await _db
        .into(_db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(key: _vaultUsed, value: 'true'),
        );
    await _vault.write(ref, secret);

    final String? replaced;
    final ConnectionRow row;
    try {
      (row, replaced) = await _db.transaction(() async {
        final known =
            await (_db.select(_db.connections)..where(
                  (c) =>
                      c.provider.equals(connection.provider) &
                      c.externalAccountId.equals(connection.externalAccountId) &
                      c.scopeId.equals(connection.scopeId),
                ))
                .getSingleOrNull();
        final id = known?.id ?? _newId();
        if (known == null) {
          await _db
              .into(_db.connections)
              .insert(
                ConnectionsCompanion.insert(
                  id: id,
                  provider: connection.provider,
                  externalAccountId: connection.externalAccountId,
                  scopeId: Value(connection.scopeId),
                  label: label,
                  secretRef: Value(ref.value),
                  state: LinkState.connected.name,
                ),
              );
        } else {
          await _update(
            ConnectionId(id),
            ConnectionsCompanion(
              label: Value(label),
              secretRef: Value(ref.value),
              state: Value(LinkState.connected.name),
            ),
          );
        }
        await _addMember(workspace, ConnectionId(id));
        final saved = await (_db.select(
          _db.connections,
        )..where((c) => c.id.equals(id))).getSingle();
        return (saved, known?.secretRef);
      });
    } catch (_) {
      await _forget(ref);
      rethrow;
    }
    if (replaced != null) await _forget(SecretRef(replaced));
    return row.toEntity();
  }

  /// Makes a known connection usable in another workspace.
  Future<void> share(ConnectionId id, WorkspaceId workspace) =>
      _db.transaction(() async {
        await _row(id);
        await _addMember(workspace, id);
      });

  /// Rejected while projects in the workspace still use the connection.
  Future<void> removeFrom(WorkspaceId workspace, ConnectionId id) =>
      _db.transaction(() async {
        final used = await projectsUsing(id);
        if (used.any((p) => p.workspaceId == workspace)) {
          throw const StorageFailure(StorageError.inUse);
        }
        await (_db.delete(_db.workspaceConnections)..where(
              (m) =>
                  m.workspaceId.equals(workspace.value) &
                  m.connectionId.equals(id.value),
            ))
            .go();
      });

  /// Every project that loses access when [id] is disconnected.
  Future<List<Project>> projectsUsing(ConnectionId id) =>
      projectsWhere(_db, _db.resources.connectionId.equals(id.value));

  Future<String?> readSecret(ConnectionId id) async {
    final ref = (await _row(id)).secretRef;
    return ref == null ? null : _vault.read(SecretRef(ref));
  }

  /// The provider refused the saved secret. It stays until the account is
  /// connected again or disconnected. False when this was known before.
  Future<bool> markRejected(ConnectionId id) async {
    final changed =
        await (_db.update(_db.connections)..where(
              (c) =>
                  c.id.equals(id.value) &
                  c.state.equals(LinkState.connected.name),
            ))
            .write(
              ConnectionsCompanion(state: Value(LinkState.needsRelink.name)),
            );
    return changed > 0;
  }

  /// Deletes the local secret and keeps projects, resources and links.
  ///
  /// When the vault refuses, nothing changes and the error is rethrown: the
  /// app must not claim that a secret is gone while it still exists.
  Future<void> disconnect(ConnectionId id) async {
    final ref = (await _row(id)).secretRef;
    if (ref != null) await _vault.delete(SecretRef(ref));
    await deleteSnapshotsOf(_db, id.value);
    await _update(
      id,
      ConnectionsCompanion(
        secretRef: const Value(null),
        state: Value(LinkState.disconnected.name),
      ),
    );
  }

  /// Run at start, before any connection is made. Deletes secrets without a
  /// connection and marks connections whose secret is gone.
  Future<void> reconcile() async {
    final stored = await _vault.refs();
    final known = await _knownRefs();
    for (final orphan in stored.difference(known)) {
      await _vault.delete(orphan);
    }
    for (final missing in known.difference(stored)) {
      await (_db.update(
        _db.connections,
      )..where((c) => c.secretRef.equals(missing.value))).write(
        ConnectionsCompanion(
          secretRef: const Value(null),
          state: Value(LinkState.needsRelink.name),
        ),
      );
    }
    if (stored.intersection(known).isEmpty) {
      await (_db.delete(
        _db.deviceSettings,
      )..where((s) => s.key.equals(_vaultUsed))).go();
    }
  }

  /// Gives up on secrets the vault no longer returns. Metadata stays, every
  /// account must be linked again. Leftovers are removed by a later
  /// [reconcile].
  Future<void> forgetSecrets() =>
      (_db.update(
        _db.connections,
      )..where((c) => c.secretRef.isNotNull())).write(
        ConnectionsCompanion(
          secretRef: const Value(null),
          state: Value(LinkState.needsRelink.name),
        ),
      );

  Future<Set<SecretRef>> _knownRefs() async {
    final rows = await (_db.select(
      _db.connections,
    )..where((c) => c.secretRef.isNotNull())).get();
    return {for (final row in rows) SecretRef(row.secretRef!)};
  }

  /// Best effort. A leftover is removed by the next [reconcile].
  Future<void> _forget(SecretRef ref) async {
    try {
      await _vault.delete(ref);
    } on VaultException {
      return;
    }
  }

  Future<void> _addMember(WorkspaceId workspace, ConnectionId id) => _db
      .into(_db.workspaceConnections)
      .insert(
        WorkspaceConnectionsCompanion.insert(
          workspaceId: workspace.value,
          connectionId: id.value,
        ),
        mode: InsertMode.insertOrIgnore,
      );

  Future<ConnectionRow> _row(ConnectionId id) async =>
      await (_db.select(
        _db.connections,
      )..where((c) => c.id.equals(id.value))).getSingleOrNull() ??
      (throw const StorageFailure(StorageError.notFound));

  Future<void> _update(ConnectionId id, ConnectionsCompanion change) =>
      (_db.update(
        _db.connections,
      )..where((c) => c.id.equals(id.value))).write(change);
}
