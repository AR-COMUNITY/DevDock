import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/mapping.dart';
import 'package:drift/drift.dart';

enum ActivityKind {
  deployed,

  /// Checks succeeded. Not a deployment that visitors see.
  passed,
  building,
  failed,
  canceled,

  /// Needs attention soon, such as an expiring certificate.
  alert,

  /// Anything else that happened.
  change;

  bool get isDeployment => switch (this) {
    deployed || passed || building || failed || canceled => true,
    alert || change => false,
  };

  bool get isAlert => this == failed || this == alert;
}

/// One entry of the local timeline. Texts hold names only, never values.
final class ActivityEvent {
  const ActivityEvent({
    required this.key,
    required this.time,
    required this.kind,
    required this.title,
    required this.subtitle,
    this.provider,
    this.projectId,
    this.environmentId,
    this.deploymentId,
    this.connectionId,
    this.resourceId,
  });

  /// Recording the same key twice keeps the first entry.
  final String key;
  final DateTime time;
  final ActivityKind kind;
  final String title;
  final String subtitle;
  final String? provider;

  /// What the entry is about, for filters and for opening it.
  final ProjectId? projectId;
  final EnvironmentId? environmentId;
  final String? deploymentId;
  final ConnectionId? connectionId;
  final ResourceId? resourceId;
}

class ActivityRepository {
  ActivityRepository(this._db, this._clock);

  static const retention = Duration(days: 30);
  static const _limit = 200;

  final AppDatabase _db;
  final Clock _clock;

  /// Newest first.
  Stream<List<ActivityEvent>> watchIn(WorkspaceId workspace) =>
      (_db.select(_db.activities)
            ..where((a) => a.workspaceId.equals(workspace.value))
            ..orderBy([
              (a) => OrderingTerm.desc(a.time),
              (a) => OrderingTerm(expression: a.eventKey),
            ])
            ..limit(_limit))
          .map(_read)
          .watch();

  Future<void> record(WorkspaceId workspace, ActivityEvent event) => _db
      .into(_db.activities)
      .insert(
        ActivitiesCompanion.insert(
          workspaceId: workspace.value,
          eventKey: event.key,
          objectId: Value(
            Uri(
              queryParameters: {
                'provider': ?event.provider,
                'project': ?event.projectId?.value,
                'environment': ?event.environmentId?.value,
                'deployment': ?event.deploymentId,
                'connection': ?event.connectionId?.value,
                'resource': ?event.resourceId?.value,
              },
            ).query,
          ),
          time: event.time,
          kind: event.kind.name,
          safeSummary: '${event.title}\n${event.subtitle}',
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// Deletes entries older than [retention].
  Future<int> prune() =>
      (_db.delete(_db.activities)..where(
            (a) => a.time.isSmallerThanValue(
              _clock.now().subtract(retention).millisecondsSinceEpoch,
            ),
          ))
          .go();

  static ActivityEvent _read(ActivityRow row) {
    final object = Uri.splitQueryString(row.objectId ?? '');
    final [title, ...rest] = row.safeSummary.split('\n');
    return ActivityEvent(
      key: row.eventKey,
      time: row.time,
      kind: enumByName(ActivityKind.values, row.kind, ActivityKind.change),
      title: title,
      subtitle: rest.join(' '),
      provider: object['provider'],
      projectId: switch (object['project']) {
        final id? => ProjectId(id),
        null => null,
      },
      environmentId: switch (object['environment']) {
        final id? => EnvironmentId(id),
        null => null,
      },
      deploymentId: object['deployment'],
      connectionId: switch (object['connection']) {
        final id? => ConnectionId(id),
        null => null,
      },
      resourceId: switch (object['resource']) {
        final id? => ResourceId(id),
        null => null,
      },
    );
  }
}
