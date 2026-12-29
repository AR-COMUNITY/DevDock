import 'package:devdock/app/providers.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsProvider = NotifierProvider<SettingsController, DeviceSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<DeviceSettings> {
  @override
  DeviceSettings build() => ref.watch(appEnvironmentProvider).settings;

  /// Saves first, so the screen never shows a protection that was not stored.
  Future<void> change(DeviceSettings Function(DeviceSettings) edit) async {
    final next = edit(state);
    await DeviceSettingsRepository(ref.read(databaseProvider)).save(next);
    if (ref.mounted) state = next;
  }
}
