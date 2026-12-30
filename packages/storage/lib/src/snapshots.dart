import 'dart:convert';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:drift/drift.dart';

final class Snapshot {
  const Snapshot(this.payload, this.fetchedAt);

  final Object? payload;
  final DateTime fetchedAt;
}

/// Last known answers of providers, for use without a connection. Callers
/// store selected fields only, never a raw response.
class SnapshotRepository {
  SnapshotRepository(this._db, this._clock);

  static const retention = Duration(days: 30);
  static const _version = 1;

  final AppDatabase _db;
  final Clock _clock;

  static String key(ConnectionId connection, List<String> parts) =>
      jsonEncode([connection.value, ...parts]);

  Future<Snapshot?> read(String key) async {
    final row =
        await (_db.select(_db.snapshots)..where(
              (s) =>
                  s.contextKey.equals(key) & s.schemaVersion.equals(_version),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    try {
      return Snapshot(jsonDecode(row.payloadAllowlist), row.fetchedAt);
    } on FormatException {
      return null;
    }
  }

  Future<DateTime> write(String key, Object? payload) async {
    final now = _clock.now();
    await _db
        .into(_db.snapshots)
        .insertOnConflictUpdate(
          SnapshotsCompanion.insert(
            contextKey: key,
            fetchedAt: now,
            expiresAt: now.add(retention),
            schemaVersion: _version,
            payloadAllowlist: jsonEncode(payload),
          ),
        );
    return now;
  }

  Future<void> prune() =>
      (_db.delete(_db.snapshots)..where(
            (s) => s.expiresAt.isSmallerThanValue(
              _clock.now().millisecondsSinceEpoch,
            ),
          ))
          .go();
}

/// Removes everything that was read with [connection].
Future<void> deleteSnapshotsOf(AppDatabase db, String connection) {
  final prefix = '[${jsonEncode(connection)},';
  return (db.delete(
    db.snapshots,
  )..where((s) => s.contextKey.substr(1, prefix.length).equals(prefix))).go();
}
