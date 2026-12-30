import 'package:devdock/app/routes.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/project_scope.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

String storageMessage(Object error) => switch (error) {
  StorageFailure(error: StorageError.invalidName) =>
    'Enter a shorter name that is not empty.',
  StorageFailure(error: StorageError.nameTaken) =>
    'This name is already in use.',
  StorageFailure(error: StorageError.inUse) => 'It is still in use.',
  StorageFailure(error: StorageError.notFound) => 'It does not exist any more.',
  _ => 'The change could not be saved. Try again.',
};

String _purpose(EnvironmentKind kind) => switch (kind) {
  EnvironmentKind.production => 'Live traffic',
  EnvironmentKind.preview => 'Pull requests',
  EnvironmentKind.staging => 'Pre-production',
  EnvironmentKind.development => 'Development build',
  EnvironmentKind.custom => 'Custom',
};

const _kinds = {
  EnvironmentKind.production: 'Production',
  EnvironmentKind.preview: 'Preview',
  EnvironmentKind.staging: 'Staging',
  EnvironmentKind.development: 'Development',
  EnvironmentKind.custom: 'Custom',
};

/// Opens the picker and then the same tab of the chosen environment.
Future<void> switchEnvironment(
  BuildContext context,
  ProjectScope scope,
  ProjectTab tab,
) async {
  final chosen = await showAppOverlay<EnvironmentId>(
    context,
    title: 'Switch environment',
    builder: (_) => _EnvironmentPicker(scope),
  );
  if (chosen == null || !context.mounted || chosen == scope.environment.id) {
    return;
  }
  context.go(projectLocation(scope.workspace, scope.project.id, chosen, tab));
}

class _EnvironmentPicker extends StatelessWidget {
  const _EnvironmentPicker(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppCard.rows(
        children: [
          for (final EnvironmentData(:environment) in scope.data.environments)
            _option(context, environment),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        padding: EdgeInsets.zero,
        child: EntryRow(
          leading: const Icon(LucideIcons.slidersHorizontal),
          title: 'Manage environments',
          onTap: () => showEnvironments(context, scope),
        ),
      ),
    ],
  );

  Widget _option(BuildContext context, Environment environment) {
    final colors = context.colors;
    final selected = environment.id == scope.environment.id;
    final host = ProjectScope(
      scope.workspace,
      scope.data,
      scope.data.environment(environment.id)!,
    ).host;
    return MergeSemantics(
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: TapSurface(
          radius: 0,
          onTap: () => Navigator.pop(context, environment.id),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(
                  selected ? LucideIcons.circleDot : LucideIcons.circle,
                  color: selected ? colors.success : colors.secondary,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(environment.name, style: context.text.titleSmall),
                      Text(
                        [_purpose(environment.kind), ?host].join(' • '),
                        style: context.text.bodySmall?.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected) const Icon(LucideIcons.check),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Add, rename and remove the environments of a project.
Future<void> showEnvironments(BuildContext context, ProjectScope scope) =>
    showAppOverlay<void>(
      context,
      title: 'Manage environments',
      builder: (_) => _EnvironmentManager(scope.workspace, scope.project.id),
    );

class _EnvironmentManager extends ConsumerWidget {
  const _EnvironmentManager(this.workspace, this.projectId);

  final WorkspaceId workspace;
  final ProjectId projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref
        .watch(workspaceDataProvider(workspace))
        .value
        ?.project(projectId);
    if (data == null) return const SizedBox.shrink();
    final projects = ref.read(projectRepositoryProvider);

    Future<void> run(Future<void> Function() change) async {
      try {
        await change();
      } on StorageFailure catch (e) {
        if (context.mounted) showMessage(context, storageMessage(e));
      }
    }

    Future<void> remove(EnvironmentData environment) async {
      final confirmed = await showConfirm(
        context,
        title: 'Remove ${environment.environment.name}?',
        message:
            'This removes the environment and its links from DevDock. Nothing '
            'is deleted at your providers.',
        confirmLabel: 'Remove',
        destructive: true,
      );
      if (confirmed) {
        await run(() => projects.deleteEnvironment(environment.environment.id));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard.rows(
          children: [
            for (final entry in data.environments)
              EntryRow(
                leading: const Icon(LucideIcons.layers),
                title: entry.environment.name,
                subtitle:
                    entry.environment.id == data.project.defaultEnvironmentId
                    ? 'Default'
                    : null,
                trailing: AppOverflowMenu(
                  label: 'Actions for ${entry.environment.name}',
                  items: [
                    AppMenuItem(
                      label: 'Rename',
                      icon: LucideIcons.pencil,
                      onSelected: () => showNameForm(
                        context,
                        title: 'Rename environment',
                        initial: entry.environment.name,
                        onSave: (name) => projects.renameEnvironment(
                          entry.environment.id,
                          name,
                        ),
                      ),
                    ),
                    AppMenuItem(
                      label: 'Make default',
                      icon: LucideIcons.star,
                      onSelected:
                          entry.environment.id ==
                              data.project.defaultEnvironmentId
                          ? null
                          : () => run(
                              () => projects.setDefaultEnvironment(
                                projectId,
                                entry.environment.id,
                              ),
                            ),
                    ),
                    AppMenuItem(
                      label: 'Remove',
                      icon: LucideIcons.trash2,
                      destructive: true,
                      onSelected: data.environments.length == 1
                          ? null
                          : () => remove(entry),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () => showAppOverlay<void>(
            context,
            title: 'Add environment',
            builder: (_) => _NewEnvironmentForm(projectId),
          ),
          icon: const Icon(LucideIcons.plus),
          label: const Text('Add environment'),
        ),
      ],
    );
  }
}

class _NewEnvironmentForm extends ConsumerStatefulWidget {
  const _NewEnvironmentForm(this.project);

  final ProjectId project;

  @override
  ConsumerState<_NewEnvironmentForm> createState() =>
      _NewEnvironmentFormState();
}

class _NewEnvironmentFormState extends ConsumerState<_NewEnvironmentForm> {
  EnvironmentKind _kind = EnvironmentKind.preview;

  @override
  Widget build(BuildContext context) => NameForm(
    label: 'Add',
    initial: _kinds[_kind]!,
    key: ValueKey(_kind),
    onSave: (name) => ref
        .read(projectRepositoryProvider)
        .addEnvironment(widget.project, NewEnvironment(name, _kind)),
    header: Align(
      alignment: Alignment.centerLeft,
      child: AppSelect(
        label: 'Kind',
        value: _kind,
        options: _kinds,
        onChanged: (kind) => setState(() => _kind = kind),
      ),
    ),
  );
}

Future<void> showNameForm(
  BuildContext context, {
  required String title,
  required String initial,
  required Future<void> Function(String name) onSave,
}) => showAppOverlay<void>(
  context,
  title: title,
  builder: (_) => NameForm(label: 'Save', initial: initial, onSave: onSave),
);

/// One name with its own error, closed once it is saved.
class NameForm extends StatefulWidget {
  const NameForm({
    required this.label,
    required this.initial,
    required this.onSave,
    this.header,
    super.key,
  });

  final String label;
  final String initial;
  final Future<void> Function(String name) onSave;
  final Widget? header;

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  late final _name = TextEditingController(text: widget.initial);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onSave(_name.text);
      if (mounted) Navigator.pop(context);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = storageMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.header != null) ...[
        widget.header!,
        const SizedBox(height: AppSpacing.lg),
      ],
      AppTextField(
        label: 'Name',
        controller: _name,
        error: _error,
        autofocus: true,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: AppSpacing.xxl),
      FormButtons(label: widget.label, onSubmit: _busy ? null : _save),
    ],
  );
}
