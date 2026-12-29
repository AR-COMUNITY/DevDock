import 'package:devdock/app/providers.dart';
import 'package:devdock/features/backup/presentation/backup_actions.dart';
import 'package:devdock/features/errors/presentation/message_screen.dart';
import 'package:devdock/features/workspaces/presentation/create_workspace.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// First run. The router leaves this screen once a workspace exists.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MessageScreen(
    title: 'Set up DevDock',
    message:
        'Manage your projects from this device. No DevDock account needed.',
    actions: [
      FilledButton(
        onPressed: () => showCreateWorkspace(context),
        child: const Text('Create workspace'),
      ),
      OutlinedButton(
        onPressed: () => importBackup(context, ref),
        child: const Text('Import backup'),
      ),
      OutlinedButton(
        onPressed: ref.watch(demoControlsProvider).enter,
        child: const Text('Try demo'),
      ),
    ],
  );
}
