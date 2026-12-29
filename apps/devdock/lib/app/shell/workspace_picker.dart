import 'package:devdock/features/workspaces/presentation/create_workspace.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves to the chosen or new workspace, or null when closed.
Future<Workspace?> showWorkspacePicker(
  BuildContext context, {
  required List<Workspace> workspaces,
  required Workspace current,
}) => showAppOverlay<Workspace>(
  context,
  title: 'Switch workspace',
  builder: (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final workspace in workspaces) ...[
        _WorkspaceOption(
          workspace: workspace,
          selected: workspace.id == current.id,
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
    ],
  ),
);

class _WorkspaceOption extends StatelessWidget {
  const _WorkspaceOption({required this.workspace, required this.selected});

  final Workspace workspace;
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
                  child: Text(workspace.name, style: context.text.titleMedium),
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
