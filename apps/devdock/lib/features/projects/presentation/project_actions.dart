import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/features/projects/presentation/project_form.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Runs a local change and tells when it failed.
Future<bool> runLocal(
  BuildContext context,
  Future<void> Function() change,
) async {
  try {
    await change();
    return true;
  } on StorageFailure catch (e) {
    if (context.mounted) showMessage(context, storageMessage(e));
    return false;
  }
}

Future<void> togglePin(BuildContext context, WidgetRef ref, Project project) =>
    runLocal(
      context,
      () => ref
          .read(projectRepositoryProvider)
          .setPinned(project.id, pinned: !project.pinned),
    );

Future<void> _setArchived(
  BuildContext context,
  WidgetRef ref,
  Project project, {
  required bool archived,
}) async {
  // Read before the wait: the card is gone afterwards.
  final projects = ref.read(projectRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  final done = await runLocal(
    context,
    () => archived
        ? projects.archive(project.id)
        : projects.unarchive(project.id),
  );
  if (!done) return;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          archived ? '${project.name} archived' : '${project.name} restored',
        ),
        action: archived
            ? SnackBarAction(
                label: 'Undo',
                onPressed: () => projects.unarchive(project.id).ignore(),
              )
            : null,
      ),
    );
}

/// Deletes the project in DevDock after its name was typed.
Future<void> _delete(
  BuildContext context,
  WidgetRef ref,
  Project project, {
  required bool leavePage,
}) async {
  final projects = ref.read(projectRepositoryProvider);
  final confirmed = await showTypedConfirm(
    context,
    title: 'Delete ${project.name}?',
    message:
        'This deletes the project, its environments and links from DevDock. '
        'Nothing is deleted at your providers.',
    name: project.name,
    confirmLabel: 'Delete project',
  );
  if (!confirmed || !context.mounted) return;
  if (leavePage) {
    context.go(sectionLocation(project.workspaceId, AppSection.projects));
  }
  await runLocal(context, () => projects.delete(project.id));
}

/// Everything that can be done to a project from a card or its page.
List<AppMenuItem> projectMenu(
  BuildContext context,
  WidgetRef ref,
  Project project, {
  bool isPage = false,
  VoidCallback? onEnvironments,
}) {
  final isArchived = project.archivedAt != null;
  return [
    if (isPage)
      AppMenuItem(
        label: project.pinned ? 'Unpin' : 'Pin',
        icon: LucideIcons.star,
        onSelected: () => togglePin(context, ref, project),
      ),
    AppMenuItem(
      label: 'Edit',
      icon: LucideIcons.settings2,
      onSelected: () => showEditProject(context, project),
    ),
    AppMenuItem(
      label: 'Rename',
      icon: LucideIcons.pencil,
      onSelected: () => showNameForm(
        context,
        title: 'Rename project',
        initial: project.name,
        onSave: (name) =>
            ref.read(projectRepositoryProvider).rename(project.id, name),
      ),
    ),
    if (onEnvironments != null)
      AppMenuItem(
        label: 'Manage environments',
        icon: LucideIcons.slidersHorizontal,
        onSelected: onEnvironments,
      ),
    AppMenuItem(
      label: isArchived ? 'Restore' : 'Archive',
      icon: isArchived ? LucideIcons.archiveRestore : LucideIcons.archive,
      onSelected: () =>
          _setArchived(context, ref, project, archived: !isArchived),
    ),
    AppMenuItem(
      label: 'Delete',
      icon: LucideIcons.trash2,
      destructive: true,
      onSelected: () => _delete(context, ref, project, leavePage: isPage),
    ),
  ];
}

/// Like [showConfirm], but the button works only after typing [name].
Future<bool> showTypedConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String name,
  required String confirmLabel,
}) async =>
    await showAppOverlay<bool>(
      context,
      title: title,
      builder: (_) => _TypedConfirm(message, name, confirmLabel),
    ) ??
    false;

class _TypedConfirm extends StatefulWidget {
  const _TypedConfirm(this.message, this.name, this.confirmLabel);

  final String message;
  final String name;
  final String confirmLabel;

  @override
  State<_TypedConfirm> createState() => _TypedConfirmState();
}

class _TypedConfirmState extends State<_TypedConfirm> {
  String _typed = '';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        widget.message,
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.secondary,
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        label: 'Type ${widget.name} to confirm',
        onChanged: (text) => setState(() => _typed = text.trim()),
      ),
      const SizedBox(height: AppSpacing.xxl),
      OverflowBar(
        alignment: MainAxisAlignment.end,
        overflowAlignment: OverflowBarAlignment.end,
        spacing: AppSpacing.md,
        overflowSpacing: AppSpacing.sm,
        children: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructiveButton,
            onPressed: _typed == widget.name
                ? () => Navigator.pop(context, true)
                : null,
            child: Text(widget.confirmLabel),
          ),
        ],
      ),
    ],
  );
}
