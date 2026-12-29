import 'package:devdock/app/providers.dart';
import 'package:devdock/features/errors/presentation/message_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// First run. Creating and importing need local storage, added in phase 03.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MessageScreen(
    title: 'Set up DevDock',
    message:
        'Manage your projects from this device. No DevDock account needed. '
        'Only the demo is available in this version.',
    actions: [
      const FilledButton(onPressed: null, child: Text('Create workspace')),
      const OutlinedButton(onPressed: null, child: Text('Import backup')),
      OutlinedButton(
        onPressed: ref.watch(demoControlsProvider).enter,
        child: const Text('Try demo'),
      ),
    ],
  );
}
