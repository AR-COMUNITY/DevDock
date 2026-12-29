import 'package:devdock/app/providers.dart';
import 'package:devdock/features/workspaces/application/workspaces_controller.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String backupName(DateTime time) {
  String two(int n) => '$n'.padLeft(2, '0');
  final day = time.toLocal();
  return 'devdock-backup-${day.year}-${two(day.month)}-${two(day.day)}.json';
}

String _count(int n, String one) => '$n $one${n == 1 ? '' : 's'}';

String _describe(BackupContents backup) {
  final date = backupName(backup.createdAt).substring(15, 25);
  return 'Backup from $date with '
      '${_count(backup.workspaceNames.length, 'workspace')}, '
      '${_count(backup.projectCount, 'project')} and '
      '${_count(backup.connectionCount, 'service')}.\n\n'
      'It is added next to your current data. Nothing is replaced. Restored '
      'services must be connected again, because backups never contain tokens.';
}

/// Saves a metadata backup where the person chooses.
Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  final environment = ref.read(appEnvironmentProvider);
  final String message;
  try {
    final bytes = await BackupService(
      environment.database,
      environment.clock,
    ).export();
    final saved = await environment.backupFiles.save(
      backupName(environment.clock.now()),
      bytes,
    );
    if (!saved) return;
    message = environment.isDemo
        ? 'Demo backup kept in memory.'
        : 'Backup saved. It contains no tokens.';
  } on Exception {
    if (context.mounted) {
      showMessage(context, 'Could not save the backup. Try again.');
    }
    return;
  }
  if (context.mounted) showMessage(context, message);
}

/// Checks a file, asks, then restores all of it or nothing.
Future<void> importBackup(BuildContext context, WidgetRef ref) async {
  final environment = ref.read(appEnvironmentProvider);
  final workspaces = ref.read(workspacesProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    final bytes = await environment.backupFiles.open(
      maxBytes: BackupService.maxBytes,
    );
    if (bytes == null) {
      if (environment.isDemo && context.mounted) {
        showMessage(context, 'No demo backup yet. Export one first.');
      }
      return;
    }
    final backup = BackupService.parse(bytes);
    if (!context.mounted) return;
    final confirmed = await showConfirm(
      context,
      title: 'Restore backup?',
      message: _describe(backup),
      confirmLabel: 'Restore',
    );
    if (!confirmed) return;
    await BackupService(
      environment.database,
      environment.clock,
    ).restore(backup);
    await workspaces.reload();
    message = 'Backup restored.';
  } on BackupFailure catch (e) {
    message = switch (e.error) {
      BackupError.notABackup => 'This is not a DevDock backup.',
      BackupError.unknownVersion =>
        'This backup is from a newer DevDock. Update the app first.',
      BackupError.damaged => 'This backup is damaged. Nothing was changed.',
      BackupError.tooLarge => 'This file is too large to be a DevDock backup.',
    };
  } on Exception {
    message = 'Could not read the file. Nothing was changed.';
  }
  // The messenger outlives the setup screen, which closes after a restore.
  if (messenger.mounted) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
