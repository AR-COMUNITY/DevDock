import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/tables.dart';
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

enum BackupError {
  /// Not a DevDock backup at all.
  notABackup,

  /// Written by a newer version of the app.
  unknownVersion,

  /// Incomplete, edited or inconsistent.
  damaged,
  tooLarge,
}

/// Carries only a code, never content of the file.
final class BackupFailure implements Exception {
  const BackupFailure(this.error);

  final BackupError error;

  @override
  String toString() => 'BackupFailure(${error.name})';
}

/// A backup that was read completely and is safe to restore.
final class BackupContents {
  const BackupContents._(this._data, this.createdAt);

  final _Data _data;
  final DateTime createdAt;

  List<String> get workspaceNames => [
    for (final w in _data.workspaces) w.name.value,
  ];
  int get projectCount => _data.projects.length;
  int get connectionCount => _data.connections.length;
}

typedef _Data = ({
  List<WorkspacesCompanion> workspaces,
  List<ProjectsCompanion> projects,
  List<EnvironmentsCompanion> environments,
  List<ConnectionsCompanion> connections,
  List<WorkspaceConnectionsCompanion> memberships,
  List<ResourcesCompanion> resources,
  List<BindingsCompanion> bindings,
  List<PreferencesCompanion> preferences,
});

/// Exports and restores metadata. Secrets, vault references, activity, cached
/// responses and device settings are never part of a backup.
class BackupService {
  BackupService(this._db, this._clock, {this._newId = randomId});

  static const format = 'devdock-backup';
  static const version = 1;
  static const maxBytes = 10 * 1024 * 1024;

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _newId;

  /// Fields are listed one by one, so a new column stays out until it is
  /// reviewed and added here.
  Future<Uint8List> export() => _db.transaction(() async {
    const utc = UtcConverter();
    final data = {
      'workspaces': [
        for (final w in await _db.select(_db.workspaces).get())
          {
            'id': w.id,
            'name': w.name,
            'createdAt': utc.toSql(w.createdAt),
            'sortOrder': w.sortOrder,
          },
      ],
      'projects': [
        for (final p in await _db.select(_db.projects).get())
          {
            'id': p.id,
            'workspaceId': p.workspaceId,
            'slug': p.slug,
            'name': p.name,
            'iconKey': p.iconKey,
            'color': p.color,
            'domain': p.domain,
            'pinned': p.pinned,
            'archivedAt': p.archivedAt == null
                ? null
                : utc.toSql(p.archivedAt!),
            'defaultEnvId': p.defaultEnvId,
            'sortOrder': p.sortOrder,
          },
      ],
      'environments': [
        for (final e in await _db.select(_db.environments).get())
          {
            'id': e.id,
            'projectId': e.projectId,
            'name': e.name,
            'kind': e.kind,
            'remoteRef': e.remoteRef,
            'sortOrder': e.sortOrder,
          },
      ],
      'connections': [
        for (final c in await _db.select(_db.connections).get())
          {
            'id': c.id,
            'provider': c.provider,
            'externalAccountId': c.externalAccountId,
            'scopeId': c.scopeId,
            'label': c.label,
          },
      ],
      'workspaceConnections': [
        for (final m in await _db.select(_db.workspaceConnections).get())
          {'workspaceId': m.workspaceId, 'connectionId': m.connectionId},
      ],
      'resources': [
        for (final r in await _db.select(_db.resources).get())
          {
            'id': r.id,
            'connectionId': r.connectionId,
            'kind': r.kind,
            'remoteId': r.remoteId,
            'safeName': r.safeName,
            'fetchedAt': utc.toSql(r.fetchedAt),
          },
      ],
      'bindings': [
        for (final b in await _db.select(_db.bindings).get())
          {
            'environmentId': b.environmentId,
            'resourceId': b.resourceId,
            'role': b.role,
          },
      ],
      'preferences': [
        for (final p in await _db.select(_db.preferences).get())
          {
            'workspaceId': p.workspaceId,
            'deviceClass': p.deviceClass,
            'key': p.key,
            'value': p.value,
          },
      ],
    };
    return sealBackup(data, createdAt: _clock.now());
  });

  /// Reads and checks [bytes] without touching the database.
  static BackupContents parse(Uint8List bytes) {
    if (bytes.length > maxBytes) throw const BackupFailure(.tooLarge);
    final Object? root;
    try {
      root = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const BackupFailure(.notABackup);
    }
    if (root is! Map<String, Object?> || root['format'] != format) {
      throw const BackupFailure(.notABackup);
    }
    final fileVersion = root['version'];
    if (fileVersion is! int || fileVersion < 1) {
      throw const BackupFailure(.damaged);
    }
    if (fileVersion > version) throw const BackupFailure(.unknownVersion);

    final data = root['data'];
    final createdAt = root['createdAt'];
    if (data is! Map<String, Object?> ||
        createdAt is! int ||
        root['sha256'] != _digest(data, createdAt)) {
      throw const BackupFailure(.damaged);
    }
    try {
      return BackupContents._(
        _read(data),
        const UtcConverter().fromSql(createdAt),
      );
    } on FormatException {
      throw const BackupFailure(.damaged);
    } on ArgumentError {
      // A date outside the supported range.
      throw const BackupFailure(.damaged);
    }
  }

  /// Adds the backup next to the existing data: everything or nothing.
  ///
  /// IDs that are already taken get a new one, and workspaces whose name is
  /// taken get a number. An account that is already known keeps its state;
  /// other connections come back without a secret and must be relinked.
  Future<void> restore(BackupContents backup) async {
    try {
      await _db.transaction(() => _insert(backup._data));
    } on Exception {
      // Constraint errors repeat values from the file, so drop the details.
      throw const BackupFailure(.damaged);
    }
  }

  Future<void> _insert(_Data data) async {
    final workspaceIds = await _freeIds(
      _db.workspaces,
      data.workspaces.map((w) => w.id.value),
    );
    final projectIds = await _freeIds(
      _db.projects,
      data.projects.map((p) => p.id.value),
    );
    final environmentIds = await _freeIds(
      _db.environments,
      data.environments.map((e) => e.id.value),
    );
    final connectionIds = await _freeIds(
      _db.connections,
      data.connections.map((c) => c.id.value),
    );
    final resourceIds = await _freeIds(
      _db.resources,
      data.resources.map((r) => r.id.value),
    );

    final existing = await _db.select(_db.workspaces).get();
    final names = {for (final w in existing) w.name.toLowerCase()};
    var order = existing.fold(-1, (m, w) => w.sortOrder > m ? w.sortOrder : m);
    for (final w in data.workspaces) {
      await _db
          .into(_db.workspaces)
          .insert(
            w.copyWith(
              id: Value(workspaceIds[w.id.value]!),
              name: Value(_freeName(w.name.value, names)),
              sortOrder: Value(++order),
            ),
          );
    }
    // Projects and environments point at each other, so the default
    // environment follows once both exist.
    for (final p in data.projects) {
      await _db
          .into(_db.projects)
          .insert(
            p.copyWith(
              id: Value(projectIds[p.id.value]!),
              workspaceId: Value(workspaceIds[p.workspaceId.value]!),
              defaultEnvId: const Value(null),
            ),
          );
    }
    for (final e in data.environments) {
      await _db
          .into(_db.environments)
          .insert(
            e.copyWith(
              id: Value(environmentIds[e.id.value]!),
              projectId: Value(projectIds[e.projectId.value]!),
            ),
          );
    }
    for (final p in data.projects) {
      final environment = p.defaultEnvId.value;
      if (environment == null) continue;
      await (_db.update(
        _db.projects,
      )..where((t) => t.id.equals(projectIds[p.id.value]!))).write(
        ProjectsCompanion(defaultEnvId: Value(environmentIds[environment])),
      );
    }

    for (final c in data.connections) {
      final known =
          await (_db.select(_db.connections)..where(
                (t) =>
                    t.provider.equals(c.provider.value) &
                    t.externalAccountId.equals(c.externalAccountId.value) &
                    t.scopeId.equals(c.scopeId.value),
              ))
              .getSingleOrNull();
      if (known != null) {
        connectionIds[c.id.value] = known.id;
      } else {
        await _db
            .into(_db.connections)
            .insert(
              c.copyWith(
                id: Value(connectionIds[c.id.value]!),
                state: Value(LinkState.needsRelink.name),
              ),
            );
      }
    }
    for (final m in data.memberships) {
      await _db
          .into(_db.workspaceConnections)
          .insert(
            WorkspaceConnectionsCompanion.insert(
              workspaceId: workspaceIds[m.workspaceId.value]!,
              connectionId: connectionIds[m.connectionId.value]!,
            ),
          );
    }
    for (final r in data.resources) {
      final connection = connectionIds[r.connectionId.value]!;
      final known =
          await (_db.select(_db.resources)..where(
                (t) =>
                    t.connectionId.equals(connection) &
                    t.kind.equals(r.kind.value) &
                    t.remoteId.equals(r.remoteId.value),
              ))
              .getSingleOrNull();
      if (known != null) {
        resourceIds[r.id.value] = known.id;
      } else {
        await _db
            .into(_db.resources)
            .insert(
              r.copyWith(
                id: Value(resourceIds[r.id.value]!),
                connectionId: Value(connection),
              ),
            );
      }
    }
    for (final b in data.bindings) {
      await _db
          .into(_db.bindings)
          .insert(
            b.copyWith(
              environmentId: Value(environmentIds[b.environmentId.value]!),
              resourceId: Value(resourceIds[b.resourceId.value]!),
            ),
          );
    }
    for (final p in data.preferences) {
      await _db
          .into(_db.preferences)
          .insert(
            p.copyWith(workspaceId: Value(workspaceIds[p.workspaceId.value]!)),
          );
    }
  }

  Future<Map<String, String>> _freeIds(
    TableInfo<Table, Object?> table,
    Iterable<String> ids,
  ) async {
    final rows = await _db
        .customSelect('SELECT id FROM "${table.actualTableName}"')
        .get();
    final taken = {for (final row in rows) row.read<String>('id')};
    return {for (final id in ids) id: taken.contains(id) ? _newId() : id};
  }

  static String _freeName(String name, Set<String> taken) {
    var candidate = name;
    for (var n = 2; !taken.add(candidate.toLowerCase()); n++) {
      final suffix = ' $n';
      final room = 60 - suffix.length;
      candidate =
          (name.length > room ? name.substring(0, room) : name) + suffix;
    }
    return candidate;
  }
}

/// Wraps [data] with the version and checksum. The checksum finds damage; it
/// is no signature and does not prove who wrote the file.
@visibleForTesting
Uint8List sealBackup(
  Map<String, Object?> data, {
  required DateTime createdAt,
  int version = BackupService.version,
}) {
  final time = const UtcConverter().toSql(createdAt);
  return utf8.encode(
    const JsonEncoder.withIndent('  ').convert({
      'format': BackupService.format,
      'version': version,
      'createdAt': time,
      'sha256': _digest(data, time),
      'data': data,
    }),
  );
}

String _digest(Map<String, Object?> data, int createdAt) =>
    sha256.convert(utf8.encode(jsonEncode([createdAt, data]))).toString();

const _damaged = FormatException();

/// Checks every type, length and reference before anything is written.
_Data _read(Map<String, Object?> data) {
  final workspaces = _rows(data, 'workspaces', (r) {
    return WorkspacesCompanion.insert(
      id: r.text('id'),
      name: r.text('name', max: 60),
      createdAt: r.time('createdAt'),
      sortOrder: r.number('sortOrder'),
    );
  });
  final projects = _rows(data, 'projects', (r) {
    return ProjectsCompanion.insert(
      id: r.text('id'),
      workspaceId: r.text('workspaceId'),
      slug: r.text('slug'),
      name: r.text('name', max: 80),
      iconKey: r.text('iconKey'),
      color: r.number('color'),
      domain: Value(r.optionalText('domain')),
      pinned: Value(r.flag('pinned')),
      archivedAt: Value(r.optionalTime('archivedAt')),
      defaultEnvId: Value(r.optionalText('defaultEnvId')),
      sortOrder: r.number('sortOrder'),
    );
  });
  final environments = _rows(data, 'environments', (r) {
    return EnvironmentsCompanion.insert(
      id: r.text('id'),
      projectId: r.text('projectId'),
      name: r.text('name', max: 60),
      kind: r.text('kind'),
      remoteRef: Value(r.optionalText('remoteRef')),
      sortOrder: r.number('sortOrder'),
    );
  });
  final connections = _rows(data, 'connections', (r) {
    return ConnectionsCompanion.insert(
      id: r.text('id'),
      provider: r.text('provider'),
      externalAccountId: r.text('externalAccountId'),
      scopeId: Value(r.text('scopeId', min: 0)),
      label: r.text('label'),
      state: LinkState.needsRelink.name,
    );
  });
  final memberships = _rows(data, 'workspaceConnections', (r) {
    return WorkspaceConnectionsCompanion.insert(
      workspaceId: r.text('workspaceId'),
      connectionId: r.text('connectionId'),
    );
  });
  final resources = _rows(data, 'resources', (r) {
    return ResourcesCompanion.insert(
      id: r.text('id'),
      connectionId: r.text('connectionId'),
      kind: r.text('kind'),
      remoteId: r.text('remoteId'),
      safeName: r.text('safeName'),
      fetchedAt: r.time('fetchedAt'),
    );
  });
  final bindings = _rows(data, 'bindings', (r) {
    return BindingsCompanion.insert(
      environmentId: r.text('environmentId'),
      resourceId: r.text('resourceId'),
      role: r.text('role'),
    );
  });
  final preferences = _rows(data, 'preferences', (r) {
    return PreferencesCompanion.insert(
      workspaceId: r.text('workspaceId'),
      deviceClass: r.text('deviceClass'),
      key: r.text('key'),
      value: r.text('value', min: 0),
    );
  });

  void check(bool ok) => ok ? null : throw _damaged;

  final workspaceIds = {for (final w in workspaces) w.id.value};
  final workspaceOf = {
    for (final p in projects) p.id.value: p.workspaceId.value,
  };
  final projectOf = {
    for (final e in environments) e.id.value: e.projectId.value,
  };
  final connectionIds = {for (final c in connections) c.id.value};
  final connectionOf = {
    for (final r in resources) r.id.value: r.connectionId.value,
  };
  final members = {
    for (final m in memberships) (m.workspaceId.value, m.connectionId.value),
  };

  check(workspaceIds.length == workspaces.length);
  check(workspaceOf.length == projects.length);
  check(projectOf.length == environments.length);
  check(connectionIds.length == connections.length);
  check(connectionOf.length == resources.length);

  check(workspaceOf.values.every(workspaceIds.contains));
  check(projectOf.values.every(workspaceOf.containsKey));
  for (final p in projects) {
    final environment = p.defaultEnvId.value;
    check(environment == null || projectOf[environment] == p.id.value);
  }
  for (final (workspace, connection) in members) {
    check(workspaceIds.contains(workspace));
    check(connectionIds.contains(connection));
  }
  check(connectionOf.values.every(connectionIds.contains));
  for (final b in bindings) {
    final workspace = workspaceOf[projectOf[b.environmentId.value]];
    final connection = connectionOf[b.resourceId.value];
    check(workspace != null && connection != null);
    check(members.contains((workspace!, connection!)));
  }
  check(preferences.every((p) => workspaceIds.contains(p.workspaceId.value)));

  return (
    workspaces: workspaces,
    projects: projects,
    environments: environments,
    connections: connections,
    memberships: memberships,
    resources: resources,
    bindings: bindings,
    preferences: preferences,
  );
}

List<T> _rows<T>(
  Map<String, Object?> data,
  String key,
  T Function(Map<String, Object?> row) read,
) {
  final rows = data[key];
  if (rows is! List<Object?>) throw _damaged;
  return [
    for (final row in rows)
      row is Map<String, Object?> ? read(row) : throw _damaged,
  ];
}

extension on Map<String, Object?> {
  String text(String key, {int min = 1, int max = 500}) {
    final value = this[key];
    if (value is! String || value.length < min || value.length > max) {
      throw _damaged;
    }
    return value;
  }

  String? optionalText(String key) => this[key] == null ? null : text(key);

  int number(String key) => switch (this[key]) {
    final int value => value,
    _ => throw _damaged,
  };

  bool flag(String key) => switch (this[key]) {
    final bool value => value,
    _ => throw _damaged,
  };

  DateTime time(String key) => const UtcConverter().fromSql(number(key));

  DateTime? optionalTime(String key) => this[key] == null ? null : time(key);
}
