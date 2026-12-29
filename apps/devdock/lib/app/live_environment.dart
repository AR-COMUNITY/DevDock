import 'dart:io';

import 'package:devdock/app/app_environment.dart';
import 'package:devdock/platform/os_backup_files.dart';
import 'package:devdock/platform/os_device_auth.dart';
import 'package:devdock/platform/os_vault.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:path_provider/path_provider.dart';

AppDatabase? _database;

/// Opens the database of this device. A retry reuses it once it is open.
Future<AppEnvironment> createLiveEnvironment() async {
  final database = _database ??= await openAppDatabase(
    File('${(await getApplicationSupportDirectory()).path}/devdock.sqlite'),
  );
  return AppEnvironment.load(
    mode: AppMode.live,
    clock: const SystemClock(),
    database: database,
    vault: OsVault(),
    deviceAuth: OsDeviceAuth(),
    backupFiles: const OsBackupFiles(),
  );
}
