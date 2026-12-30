import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/features/projects/presentation/project_actions.dart';
import 'package:devdock/features/workspaces/application/workspaces_controller.dart';
import 'package:devdock/features/workspaces/presentation/create_workspace.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves to the chosen or new workspace, or null when closed.
Future<Workspace?> showWorkspacePicker(
  BuildContext context, {
  required Workspace current,
}) => showAppOverlay<Workspace>(
  context,
  title: 'Switch workspace',
  builder: (_) => _WorkspacePicker(current),
);

class _WorkspacePicker extends ConsumerWidget {
  const _WorkspacePicker(this.current);

  final Workspace current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(projectCountsProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final workspace in ref.watch(workspacesProvider)) ...[
          _WorkspaceOption(
            workspace: workspace,
            selected: workspace.id == current.id,
            projects: counts == null ? null : counts[workspace.id] ?? 0,
          ),
          const Divider(),
        ],
        const SizedBox(height: AppSpacing.xxl),
        FilledButton.icon(
          onPressed: () async {
            final created = await showCreateWorkspace(context);
            if (created != null && context.mounted) {
              Navigator.pop(context, created);
            }
          },
          icon: const Icon(LucideIcons.plus),
          label: const Text('Create workspace'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: () => showAppOverlay<void>(
            context,
            title: 'Manage workspaces',
            builder: (_) => const _WorkspaceManager(),
          ),
          icon: const Icon(LucideIcons.slidersHorizontal),
          label: const Text('Manage workspaces'),
        ),
      ],
    );
  }
}

class _WorkspaceManager extends ConsumerWidget {
  const _WorkspaceManager();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(workspacesProvider.notifier);

    Future<void> delete(Workspace workspace) async {
      final confirmed = await showTypedConfirm(
        context,
        title: 'Delete ${workspace.name}?',
        message:
            'This deletes the workspace and its projects from this device. '
            'Nothing is deleted at your providers.',
        name: workspace.name,
        confirmLabel: 'Delete workspace',
      );
      if (!confirmed || !context.mounted) return;
      // The open page may belong to it, so both sheets close first.
      final router = GoRouter.of(context);
      Navigator.of(context)
        ..pop()
        ..pop();
      router.go('/');
      await controller.delete(workspace.id);
    }

    return AppCard.rows(
      children: [
        for (final workspace in ref.watch(workspacesProvider))
          EntryRow(
            leading: const Icon(LucideIcons.layers),
            title: workspace.name,
            trailing: AppOverflowMenu(
              label: 'Actions for ${workspace.name}',
              items: [
                AppMenuItem(
                  label: 'Rename',
                  icon: LucideIcons.pencil,
                  onSelected: () => showNameForm(
                    context,
                    title: 'Rename workspace',
                    initial: workspace.name,
                    onSave: (name) => controller.rename(workspace.id, name),
                  ),
                ),
                AppMenuItem(
                  label: 'Delete',
                  icon: LucideIcons.trash2,
                  destructive: true,
                  onSelected: () => delete(workspace),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WorkspaceOption extends StatelessWidget {
  const _WorkspaceOption({
    required this.workspace,
    required this.selected,
    required this.projects,
  });

  final Workspace workspace;

  /// Null until it is known.
  final int? projects;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: TapSurface(
          onTap: () => Navigator.pop(context, workspace),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.elevated,
                    border: Border.all(color: colors.border),
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: const Icon(LucideIcons.layers),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(workspace.name, style: context.text.titleMedium),
                      Text(
                        projects == null ? '' : plural(projects!, 'project'),
                        style: context.text.bodyMedium?.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? LucideIcons.check : LucideIcons.circle,
                  color: selected ? colors.primary : colors.secondary,
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact button above the Projects title.
class WorkspaceButton extends StatelessWidget {
  const WorkspaceButton({required this.name, required this.onTap, super.key});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.layers, size: 20),
        const SizedBox(width: AppSpacing.md),
        Flexible(child: Text(name, semanticsLabel: 'Workspace $name. Switch')),
        const SizedBox(width: AppSpacing.lg),
        const Icon(LucideIcons.chevronDown, size: 18),
      ],
    ),
  );
}

/// Sidebar version, or only the avatar in the rail.
class WorkspaceTile extends StatelessWidget {
  const WorkspaceTile({
    required this.name,
    required this.compact,
    required this.onTap,
    super.key,
  });

  final String name;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final avatar = InitialsAvatar(name);
    final tile = MergeSemantics(
      child: Semantics(
        button: true,
        label: 'Workspace $name. Switch',
        child: TapSurface(
          onTap: onTap,
          borderColor: compact ? null : context.colors.border,
          child: ExcludeSemantics(
            child: compact
                ? Center(child: avatar)
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        avatar,
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Projects',
                                style: context.text.bodySmall?.copyWith(
                                  color: context.colors.secondary,
                                ),
                              ),
                              Text(name, style: context.text.labelLarge),
                            ],
                          ),
                        ),
                        const Icon(LucideIcons.chevronDown, size: 18),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
    return compact
        ? Tooltip(message: name, excludeFromSemantics: true, child: tile)
        : tile;
  }
}
