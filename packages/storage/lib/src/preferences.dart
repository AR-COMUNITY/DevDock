import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';

/// View choices of one workspace. [anyDevice] holds the ones that do not
/// depend on the window width.
class PreferenceRepository {
  PreferenceRepository(this._db);

  static const anyDevice = '';

  final AppDatabase _db;

  Future<Map<(String deviceClass, String key), String>> load(
    WorkspaceId workspace,
  ) async => {
    for (final row in await (_db.select(
      _db.preferences,
    )..where((p) => p.workspaceId.equals(workspace.value))).get())
      (row.deviceClass, row.key): row.value,
  };

  Future<void> save(
    WorkspaceId workspace,
    String key,
    String value, {
    String deviceClass = anyDevice,
  }) => _db
      .into(_db.preferences)
      .insertOnConflictUpdate(
        PreferencesCompanion.insert(
          workspaceId: workspace.value,
          deviceClass: deviceClass,
          key: key,
          value: value,
        ),
      );
}
