import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/mapping.dart';

enum AppearanceMode { dark, light, system }

/// Settings of this device. They stay out of backups, so restoring a file can
/// never turn off the lock or read-only mode.
final class DeviceSettings {
  const DeviceSettings({
    this.appLock = false,
    this.autoLock = const Duration(minutes: 5),
    this.readOnly = false,
    this.appearance = AppearanceMode.dark,
    this.sidebarCollapsed = false,
  });

  static const autoLockChoices = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(minutes: 30),
  ];

  final bool appLock;
  final Duration autoLock;
  final bool readOnly;
  final AppearanceMode appearance;
  final bool sidebarCollapsed;

  DeviceSettings copyWith({
    bool? appLock,
    Duration? autoLock,
    bool? readOnly,
    AppearanceMode? appearance,
    bool? sidebarCollapsed,
  }) => DeviceSettings(
    appLock: appLock ?? this.appLock,
    autoLock: autoLock ?? this.autoLock,
    readOnly: readOnly ?? this.readOnly,
    appearance: appearance ?? this.appearance,
    sidebarCollapsed: sidebarCollapsed ?? this.sidebarCollapsed,
  );
}

class DeviceSettingsRepository {
  DeviceSettingsRepository(this._db);

  final AppDatabase _db;

  Future<DeviceSettings> load() async {
    final rows = await _db.select(_db.deviceSettings).get();
    final values = {for (final row in rows) row.key: row.value};
    const defaults = DeviceSettings();
    final minutes = int.tryParse(values['autoLockMinutes'] ?? '');
    return DeviceSettings(
      // Unknown values keep protections on rather than off.
      appLock: (values['appLock'] ?? 'false') != 'false',
      readOnly: (values['readOnly'] ?? 'false') != 'false',
      autoLock:
          DeviceSettings.autoLockChoices
              .where((d) => d.inMinutes == minutes)
              .firstOrNull ??
          defaults.autoLock,
      appearance: enumByName(
        AppearanceMode.values,
        values['appearance'] ?? '',
        defaults.appearance,
      ),
      sidebarCollapsed: values['sidebarCollapsed'] == 'true',
    );
  }

  Future<void> save(DeviceSettings settings) => _db.transaction(() async {
    for (final MapEntry(:key, :value) in {
      'appLock': '${settings.appLock}',
      'autoLockMinutes': '${settings.autoLock.inMinutes}',
      'readOnly': '${settings.readOnly}',
      'appearance': settings.appearance.name,
      'sidebarCollapsed': '${settings.sidebarCollapsed}',
    }.entries) {
      await _db
          .into(_db.deviceSettings)
          .insertOnConflictUpdate(
            DeviceSettingsCompanion.insert(key: key, value: value),
          );
    }
  });
}
