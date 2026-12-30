import 'dart:io';

import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/app_secrets.dart';
import 'package:devdock/platform/os_backup_files.dart';
import 'package:devdock/platform/os_device_auth.dart';
import 'package:devdock/platform/os_links.dart';
import 'package:devdock/platform/os_vault.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_github/devdock_provider_github.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:path_provider/path_provider.dart';

AppDatabase? _database;

/// Opens the database of this device. A retry reuses it once it is open.
Future<AppEnvironment> createLiveEnvironment() async {
  final database = _database ??= await openAppDatabase(
    File('${(await getApplicationSupportDirectory()).path}/devdock.sqlite'),
  );
  final vault = OsVault();
  final secrets = AppSecrets(ConnectionRepository(database, vault));
  return AppEnvironment.load(
    mode: AppMode.live,
    clock: const SystemClock(),
    database: database,
    vault: vault,
    secrets: secrets,
    providers: ProviderRegistry([
      GitHubProvider(TransportDeps(secrets: secrets)),
    ]),
    openLink: openInBrowser,
    deviceAuth: OsDeviceAuth(),
    backupFiles: const OsBackupFiles(),
  );
}
