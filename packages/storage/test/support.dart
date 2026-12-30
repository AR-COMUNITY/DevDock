import 'dart:io';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:test/test.dart';

/// Looks like a token but is not one. It must never leave the vault.
const sentinel = 'devdock_fake_sentinel_3f9a7c';

final now = DateTime.utc(2026, 12, 30, 3, 25);

final fixture = File('../../fixtures/demo.json').readAsStringSync();

Matcher failsWith(StorageError error) =>
    throwsA(isA<StorageFailure>().having((e) => e.error, 'error', error));

/// Everything a test needs on one database.
class Store {
  Store([AppDatabase? database]) : db = database ?? AppDatabase.memory();

  final AppDatabase db;
  final vault = MemoryVault();
  final clock = FixedClock(now);

  late final workspaces = WorkspaceRepository(db, clock);
  late final projects = ProjectRepository(db, clock);
  late final resources = ResourceRepository(db, clock);
  late final connections = ConnectionRepository(db, vault);
  late final backups = BackupService(db, clock);
  late final data = WorkspaceDataRepository(db);
  late final deployments = DeploymentRepository(db, clock);
  late final activity = ActivityRepository(db, clock);
  late final snapshots = SnapshotRepository(db, clock);
  late final settings = DeviceSettingsRepository(db);

  Future<Project> project(Workspace workspace, String name) => projects.create(
    workspace.id,
    name: name,
    iconKey: 'A',
    color: 0xFFFFFFFF,
  );

  Future<Connection> connect(
    Workspace workspace, {
    String provider = 'ssh',
    String account = 'vps-1',
  }) => connections.connect(
    workspace.id,
    NewConnection(provider: provider, externalAccountId: account, label: 'VPS'),
    sentinel,
  );

  Future<Resource> server(Connection connection) async {
    await resources.upsertAll(connection.id, const [
      RemoteResource(kind: 'server', remoteId: 'srv-1', safeName: 'Main VPS'),
    ]);
    return (await resources.of(connection.id)).single;
  }

  Future<Binding> bind(Project project, Resource resource) async {
    final binding = Binding(
      environmentId: project.defaultEnvironmentId!,
      resourceId: resource.id,
      role: 'server',
    );
    await resources.bind(binding);
    return binding;
  }

  /// Row counts and values of every table, to prove that nothing changed.
  Future<String> dump() async {
    final out = StringBuffer();
    for (final table in db.allTables) {
      final rows = await db
          .customSelect('SELECT * FROM "${table.actualTableName}"')
          .get();
      out.writeln('${table.actualTableName}: ${rows.map((r) => r.data)}');
    }
    return '$out';
  }
}
