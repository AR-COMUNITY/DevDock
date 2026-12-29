import 'package:devdock_core/devdock_core.dart';
import 'package:drift/drift.dart';
import 'package:devdock_storage/src/database.dart';

class ActivityRepository {
  ActivityRepository(this._db, this._clock);

  static const retention = Duration(days: 30);

  final AppDatabase _db;
  final Clock _clock;

  /// Deletes entries older than [retention].
  Future<int> prune() =>
      (_db.delete(_db.activities)..where(
            (a) => a.time.isSmallerThanValue(
              _clock.now().subtract(retention).millisecondsSinceEpoch,
            ),
          ))
          .go();
}
