import 'package:devdock/features/workspaces/application/workspaces_controller.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves to the new workspace, or null when closed.
Future<Workspace?> showCreateWorkspace(BuildContext context) =>
    showAppOverlay<Workspace>(
      context,
      title: 'Create workspace',
      builder: (_) => const _CreateWorkspaceForm(),
    );

class _CreateWorkspaceForm extends ConsumerStatefulWidget {
  const _CreateWorkspaceForm();

  @override
  ConsumerState<_CreateWorkspaceForm> createState() =>
      _CreateWorkspaceFormState();
}

class _CreateWorkspaceFormState extends ConsumerState<_CreateWorkspaceForm> {
  final _name = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final workspace = await ref
          .read(workspacesProvider.notifier)
          .create(_name.text);
      if (mounted) Navigator.pop(context, workspace);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (e) {
          StorageFailure(error: StorageError.invalidName) =>
            'Enter a name of 1 to 60 characters.',
          StorageFailure(error: StorageError.nameTaken) =>
            'You already have a workspace with this name.',
          _ => 'Could not save the workspace. Try again.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        label: 'Name',
        controller: _name,
        hint: 'For example, Personal',
        helper: 'Groups projects on this device.',
        error: _error,
        autofocus: true,
        onSubmitted: (_) => _create(),
      ),
      const SizedBox(height: AppSpacing.xxl),
      OverflowBar(
        alignment: MainAxisAlignment.end,
        overflowAlignment: OverflowBarAlignment.end,
        spacing: AppSpacing.md,
        overflowSpacing: AppSpacing.sm,
        children: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _busy ? null : _create,
            child: const Text('Create'),
          ),
        ],
      ),
    ],
  );
}
