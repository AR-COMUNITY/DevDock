import 'package:devdock/app/app_secrets.dart';
import 'package:devdock/features/backup/application/backup_files.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';

enum AppMode { live, demo }

/// Shows a page in the browser. False when that is not possible.
typedef LinkOpener = Future<bool> Function(Uri link);

/// Everything that differs between the live app and the demo, plus the state
/// that must be known before the first frame.
///
/// Switching environments rebuilds the whole provider scope, so no state is
/// shared between live and demo.
final class AppEnvironment {
  const AppEnvironment._({
    required this.mode,
    required this.clock,
    required this.idleClock,
    required this.database,
    required this.vault,
    required this.deviceAuth,
    required this.backupFiles,
    required this.secrets,
    required this.providers,
    required this.openLink,
    required this.workspaces,
    required this.settings,
    required this.vaultFailed,
    required this.utcOffset,
  });

  /// Reads the saved state and makes the vault match the database.
  static Future<AppEnvironment> load({
    required AppMode mode,
    required Clock clock,
    required AppDatabase database,
    required SecretVault vault,
    required DeviceAuth deviceAuth,
    required BackupFiles backupFiles,
    AppSecrets? secrets,
    ProviderRegistry? providers,
    LinkOpener? openLink,
    Duration? utcOffset,
    Clock idleClock = const SystemClock(),
  }) async {
    await ActivityRepository(database, clock).prune();
    await SnapshotRepository(database, clock).prune();
    await ActionLogRepository(database, clock).recover();
    final connections = ConnectionRepository(database, vault);
    var vaultFailed = false;
    if (await connections.mayHaveSecrets()) {
      try {
        await connections.reconcile();
      } on VaultException {
        vaultFailed = await connections.hasSecrets();
      }
    }
    return AppEnvironment._(
      mode: mode,
      clock: clock,
      idleClock: idleClock,
      database: database,
      vault: vault,
      deviceAuth: deviceAuth,
      backupFiles: backupFiles,
      secrets: secrets ?? AppSecrets(connections),
      providers: providers ?? ProviderRegistry(),
      openLink: openLink,
      workspaces: await WorkspaceRepository(database, clock).all(),
      settings: await DeviceSettingsRepository(database).load(),
      vaultFailed: vaultFailed,
      utcOffset: utcOffset,
    );
  }

  final AppMode mode;
  final Clock clock;

  /// Measures inactivity. Unlike [clock] it also runs in the demo.
  final Clock idleClock;
  final AppDatabase database;
  final SecretVault vault;
  final DeviceAuth deviceAuth;
  final BackupFiles backupFiles;

  /// The same one that [providers] ask.
  final AppSecrets secrets;
  final ProviderRegistry providers;

  /// Null in the demo, whose sites do not exist.
  final LinkOpener? openLink;

  /// State at load time. Providers keep the current values.
  final List<Workspace> workspaces;
  final DeviceSettings settings;

  /// Saved connections exist but their secrets cannot be read.
  final bool vaultFailed;

  /// Fixed for the demo, so it looks the same everywhere. Null uses the time
  /// zone of the device.
  final Duration? utcOffset;

  bool get isDemo => mode == AppMode.demo;

  /// The same environment with its state read again.
  Future<AppEnvironment> reload() => load(
    mode: mode,
    clock: clock,
    idleClock: idleClock,
    database: database,
    vault: vault,
    deviceAuth: deviceAuth,
    backupFiles: backupFiles,
    secrets: secrets,
    providers: providers,
    openLink: openLink,
    utcOffset: utcOffset,
  );
}
