import 'package:drift/drift.dart';

/// Stores UTC milliseconds, so values never depend on the device time zone.
class UtcConverter extends TypeConverter<DateTime, int> {
  const UtcConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

@DataClassName('WorkspaceRow')
class Workspaces extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get createdAt => integer().map(const UtcConverter())();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProjectRow')
@TableIndex(
  name: 'projects_by_workspace',
  columns: {#workspaceId, #archivedAt, #sortOrder},
)
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId =>
      text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get slug => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get iconKey => text()();
  IntColumn get color => integer()();
  TextColumn get domain => text().nullable()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  IntColumn get archivedAt => integer().map(const UtcConverter()).nullable()();
  TextColumn get defaultEnvId => text().nullable().references(
    Environments,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {workspaceId, slug},
  ];
}

@DataClassName('EnvironmentRow')
class Environments extends Table {
  TextColumn get id => text()();
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get kind => text()();
  TextColumn get remoteRef => text().nullable()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {projectId, name},
  ];
}

@DataClassName('ConnectionRow')
class Connections extends Table {
  TextColumn get id => text()();
  TextColumn get provider => text()();
  TextColumn get externalAccountId => text()();
  TextColumn get scopeId => text().withDefault(const Constant(''))();
  TextColumn get label => text()();

  /// Opaque vault reference. The secret itself never enters the database.
  TextColumn get secretRef => text().nullable().unique()();
  TextColumn get state => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {provider, externalAccountId, scopeId},
  ];
}

@DataClassName('WorkspaceConnectionRow')
class WorkspaceConnections extends Table {
  TextColumn get workspaceId =>
      text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get connectionId =>
      text().references(Connections, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {workspaceId, connectionId};
}

@DataClassName('ResourceRow')
class Resources extends Table {
  TextColumn get id => text()();
  TextColumn get connectionId =>
      text().references(Connections, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  TextColumn get remoteId => text()();
  TextColumn get safeName => text()();
  IntColumn get fetchedAt => integer().map(const UtcConverter())();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {connectionId, kind, remoteId},
  ];
}

@DataClassName('BindingRow')
@TableIndex(name: 'bindings_by_resource', columns: {#resourceId})
class Bindings extends Table {
  TextColumn get environmentId =>
      text().references(Environments, #id, onDelete: KeyAction.cascade)();

  /// Restrict: a linked resource cannot disappear without unlinking first.
  TextColumn get resourceId =>
      text().references(Resources, #id, onDelete: KeyAction.restrict)();
  TextColumn get role => text()();

  @override
  Set<Column> get primaryKey => {environmentId, resourceId, role};
}

@DataClassName('DeploymentRow')
@TableIndex(
  name: 'deployments_by_time',
  columns: {#resourceId, #environmentId, #startedAt},
)
class Deployments extends Table {
  TextColumn get resourceId =>
      text().references(Resources, #id, onDelete: KeyAction.cascade)();
  TextColumn get remoteId => text()();

  /// Null for runs of a repository, which belong to no environment.
  TextColumn get environmentId => text().nullable().references(
    Environments,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get ref => text().nullable()();
  TextColumn get sha => text().nullable()();
  TextColumn get message => text().nullable()();
  TextColumn get state => text()();
  BoolColumn get isLive => boolean().withDefault(const Constant(false))();
  IntColumn get startedAt => integer().map(const UtcConverter())();
  IntColumn get durationMs => integer().nullable()();

  /// Added in schema version 3.
  TextColumn get name => text().nullable()();

  @override
  Set<Column> get primaryKey => {resourceId, remoteId};
}

@DataClassName('ActivityRow')
@TableIndex(name: 'activities_by_time', columns: {#workspaceId, #time})
class Activities extends Table {
  TextColumn get workspaceId =>
      text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get eventKey => text()();
  TextColumn get objectId => text().nullable()();
  IntColumn get time => integer().map(const UtcConverter())();
  TextColumn get kind => text()();
  TextColumn get safeSummary => text()();

  @override
  Set<Column> get primaryKey => {workspaceId, eventKey};
}

// Added in schema version 2.

@DataClassName('SnapshotRow')
class Snapshots extends Table {
  TextColumn get contextKey => text()();
  IntColumn get fetchedAt => integer().map(const UtcConverter())();
  IntColumn get expiresAt => integer().map(const UtcConverter())();
  IntColumn get schemaVersion => integer()();

  /// Allowlisted fields only, never a raw provider response.
  TextColumn get payloadAllowlist => text()();

  @override
  Set<Column> get primaryKey => {contextKey};
}

/// Per-workspace view choices, separate for each window class.
@DataClassName('PreferenceRow')
class Preferences extends Table {
  TextColumn get workspaceId =>
      text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get deviceClass => text()();
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {workspaceId, deviceClass, key};
}

/// Settings of this device. Never exported.
@DataClassName('DeviceSettingRow')
class DeviceSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('ActionRecordRow')
class ActionRecords extends Table {
  TextColumn get requestId => text()();
  TextColumn get contextKey => text()();
  TextColumn get operation => text()();
  IntColumn get startedAt => integer().map(const UtcConverter())();
  TextColumn get result => text()();
  TextColumn get providerRequestId => text().nullable()();

  @override
  Set<Column> get primaryKey => {requestId};
}
