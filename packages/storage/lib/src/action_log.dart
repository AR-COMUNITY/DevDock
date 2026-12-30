import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:drift/drift.dart';

/// History of writes on this device. Holds IDs and results only.
class ActionLogRepository implements ActionLog {
  ActionLogRepository(this._db, this._clock);

  static const retention = Duration(days: 30);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Future<void> started({
    required String requestId,
    required String target,
    required String operation,
    required DateTime time,
  }) => _db
      .into(_db.actionRecords)
      .insert(
        ActionRecordsCompanion.insert(
          requestId: requestId,
          contextKey: target,
          operation: operation,
          startedAt: time,
          result: ActionResult.started.name,
        ),
      );

  @override
  Future<void> finished(
    String requestId,
    ActionResult result, {
    String? providerRequestId,
  }) =>
      (_db.update(
        _db.actionRecords,
      )..where((a) => a.requestId.equals(requestId))).write(
        ActionRecordsCompanion(
          result: Value(result.name),
          providerRequestId: Value.absentIfNull(providerRequestId),
        ),
      );

  /// Run at start. A write that was cut off by a crash has an unknown result.
  /// Also deletes entries older than [retention].
  Future<void> recover() => _db.transaction(() async {
    await (_db.update(
      _db.actionRecords,
    )..where((a) => a.result.equals(ActionResult.started.name))).write(
      ActionRecordsCompanion(result: Value(ActionResult.unknown.name)),
    );
    await (_db.delete(_db.actionRecords)..where(
          (a) => a.startedAt.isSmallerThanValue(
            _clock.now().subtract(retention).millisecondsSinceEpoch,
          ),
        ))
        .go();
  });
}
