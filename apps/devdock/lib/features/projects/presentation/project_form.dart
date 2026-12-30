import 'package:devdock/app/routes.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Creates a project and opens it.
Future<void> showNewProject(BuildContext context, WorkspaceId workspace) async {
  final project = await showAppOverlay<Project>(
    context,
    title: 'New project',
    builder: (_) => _ProjectForm(workspace, null),
  );
  final environment = project?.defaultEnvironmentId;
  if (environment != null && context.mounted) {
    context.go(projectLocation(workspace, project!.id, environment));
  }
}

Future<void> showEditProject(BuildContext context, Project project) =>
    showAppOverlay<Project>(
      context,
      title: 'Edit project',
      builder: (_) => _ProjectForm(project.workspaceId, project),
    );

/// A plain host name, or null when [text] is not one.
String? parseDomain(String text) {
  final host = text
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp('^https?://'), '')
      .replaceFirst(RegExp(r'/$'), '');
  final valid = RegExp(
    r'^(?=.{4,253}$)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]$',
  );
  return valid.hasMatch(host) ? host : null;
}

class _ProjectForm extends ConsumerStatefulWidget {
  const _ProjectForm(this.workspace, this.project);

  final WorkspaceId workspace;

  /// Null for a new project.
  final Project? project;

  @override
  ConsumerState<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends ConsumerState<_ProjectForm> {
  static const _optional = {
    EnvironmentKind.preview: 'Preview',
    EnvironmentKind.staging: 'Staging',
    EnvironmentKind.development: 'Development',
  };

  late final _name = TextEditingController(text: widget.project?.name);
  late final _domain = TextEditingController(text: widget.project?.domain);
  late int _color = widget.project?.color ?? projectColors.keys.first;

  /// Null follows the letters of the name.
  late String? _icon = switch (widget.project?.iconKey) {
    final key? when projectIcons.containsKey(key) => key,
    _ => null,
  };
  final Set<EnvironmentKind> _environments = {};
  String? _nameError;
  String? _domainError;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _domain.dispose();
    super.dispose();
  }

  String get _letters {
    final project = widget.project;
    // Keeps letters that were chosen on purpose, such as AR for Portfolio.
    if (project != null &&
        _name.text == project.name &&
        !projectIcons.containsKey(project.iconKey)) {
      return project.iconKey;
    }
    return InitialsAvatar.initialsOf(_name.text);
  }

  Future<void> _save() async {
    if (_busy) return;
    final hasDomain = _domain.text.trim().isNotEmpty;
    final domain = parseDomain(_domain.text);
    setState(() {
      _nameError = null;
      _domainError = hasDomain && domain == null
          ? 'Enter a domain such as example.com.'
          : null;
    });
    if (_domainError != null) return;
    setState(() => _busy = true);
    final projects = ref.read(projectRepositoryProvider);
    try {
      var project = widget.project;
      if (project == null) {
        project = await projects.create(
          widget.workspace,
          name: _name.text,
          iconKey: _icon ?? _letters,
          color: _color,
          domain: domain,
          environments: [
            NewEnvironment.production,
            for (final MapEntry(:key, value: name) in _optional.entries)
              if (_environments.contains(key)) NewEnvironment(name, key),
          ],
        );
      } else {
        await projects.update(
          project.id,
          name: _name.text,
          domain: domain,
          iconKey: _icon ?? _letters,
          color: _color,
        );
      }
      if (mounted) Navigator.pop(context, project);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _nameError = storageMessage(e);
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
        hint: 'My app',
        error: _nameError,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        label: 'Domain (optional)',
        controller: _domain,
        hint: 'example.com',
        error: _domainError,
        mono: true,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: AppSpacing.lg),
      Text('Icon', style: context.text.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final key in [null, ...projectIcons.keys])
            _Swatch(
              label: key ?? 'Letters',
              selected: key == _icon,
              onTap: () => setState(() => _icon = key),
              child: ProjectAvatar(
                color: Color(_color),
                icon: projectIcons[key],
                letters: key == null ? _letters : null,
                size: 36,
              ),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      Text('Color', style: context.text.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final MapEntry(:key, value: name) in projectColors.entries)
            _Swatch(
              label: name,
              selected: key == _color,
              onTap: () => setState(() => _color = key),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(key),
                  border: Border.all(color: context.colors.border),
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 28),
              ),
            ),
        ],
      ),
      if (widget.project == null) ...[
        const SizedBox(height: AppSpacing.lg),
        Text('Environments besides Production', style: context.text.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final MapEntry(:key, value: name) in _optional.entries)
              FilterPill(
                label: name,
                selected: _environments.contains(key),
                onTap: () => setState(() {
                  if (!_environments.remove(key)) _environments.add(key);
                }),
              ),
          ],
        ),
      ],
      const SizedBox(height: AppSpacing.xxl),
      FormButtons(
        label: widget.project == null ? 'Create project' : 'Save',
        onSubmit: _busy ? null : _save,
      ),
    ],
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: label,
      child: SizedBox.square(
        dimension: 48,
        child: TapSurface(
          onTap: onTap,
          borderColor: selected
              ? context.colors.primary
              : context.colors.border,
          child: Center(child: child),
        ),
      ),
    ),
  );
}
