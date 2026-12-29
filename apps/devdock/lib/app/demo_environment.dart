import 'package:devdock/app/app_environment.dart';
import 'package:devdock/features/backup/application/backup_files.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/services.dart';

/// Everything lives in memory: no files, no keychain, no device unlock.
/// `assets/demo.json` is a copy of `fixtures/demo.json`; a test compares them.
Future<AppEnvironment> createDemoEnvironment() async {
  final fixture = await rootBundle.loadString('assets/demo.json', cache: false);
  final database = AppDatabase.memory();
  await seedDemo(database, fixture);
  return AppEnvironment.load(
    mode: AppMode.demo,
    clock: FixedClock(demoTime(fixture)),
    database: database,
    vault: MemoryVault(),
    deviceAuth: FakeDeviceAuth(),
    backupFiles: MemoryBackupFiles(),
  );
}
