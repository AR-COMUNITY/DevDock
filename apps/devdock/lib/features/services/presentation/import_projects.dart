import 'package:devdock/app/providers.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/features/projects/presentation/resource_rows.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/features/workspaces/application/workspaces_controller.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Creates local projects from what an account holds. Changes nothing there.
Future<void> showImportProjects(
  BuildContext context,
  WorkspaceId workspace, {
  ConnectionId? connection,
}) async {
  final count = await showAppOverlay<int>(
    context,
    title: 'Import projects',
    builder: (_) => _ImportProjects(workspace, connection),
  );
  if (count != null && context.mounted) {
    showMessage(context, '${plural(count, 'project')} imported');
  }
}

/// `arifzyn/my-shop_web` becomes "My Shop Web".
String projectNameOf(String resource) => resource
    .split('/')
    .last
    .split(RegExp('[-_. ]+'))
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

class _ImportProjects extends ConsumerStatefulWidget {
  const _ImportProjects(this.workspace, this.connection);

  final WorkspaceId workspace;
  final ConnectionId? connection;

  @override
  ConsumerState<_ImportProjects> createState() => _ImportProjectsState();
}

class _ImportProjectsState extends ConsumerState<_ImportProjects> {
  static const _kinds = {'project', 'repository'};

  /// An organization can have thousands of repositories.
  static const _pageSize = 50;

  final _search = TextEditingController();
  int _shown = _pageSize;

  late ConnectionId? _connection = widget.connection;
  final Map<ResourceId, Resource> _selected = {};

  /// Existing projects to add a resource to, instead of creating a new one.
  final Map<ResourceId, Project> _existing = {};
  late WorkspaceId _target = widget.workspace;
  int _done = 0;
  bool _preview = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _import(Map<ResourceId, String> names) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final projects = ref.read(projectRepositoryProvider);
    final resources = ref.read(resourceRepositoryProvider);
    final connections = ref.read(connectionRepositoryProvider);
    final database = ref.read(databaseProvider);
    final target = _target;
    final colors = projectColors.keys.toList();
    Object? failure;
    for (final resource in _selected.values.toList()) {
      try {
        await database.transaction(() async {
          // Another window or a double tap may have been faster.
          if ((await resources.projectsUsingSame(resource.id))
              .any((p) => p.workspaceId == target)) {
            return;
          }
          if (target != widget.workspace) {
            await connections.share(resource.connectionId, target);
          }
          final environment =
              _existing[resource.id]?.defaultEnvironmentId ??
              (await projects.create(
                target,
                name: names[resource.id]!,
                iconKey: InitialsAvatar.initialsOf(names[resource.id]!),
                color: colors[_done % colors.length],
              )).defaultEnvironmentId!;
          await resources.bind(
            Binding(
              environmentId: environment,
              resourceId: resource.id,
              role: roleOfKind(resource.kind),
            ),
          );
        });
        _done++;
        _selected.remove(resource.id);
      } on Exception catch (e) {
        // The others are still imported, and this one can be tried again.
        failure = e;
      }
    }
    ref.read(syncProvider(widget.workspace).notifier).refresh().ignore();
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context, _done);
      return;
    }
    setState(() {
      _busy = false;
      _error = [
        if (_done > 0) '${plural(_done, 'project')} imported.',
        'Not imported: '
            '${[for (final r in _selected.values) r.safeName].join(', ')}.',
        storageMessage(failure!),
      ].join(' ');
    });
  }

  /// Names for the new projects. When one is taken, the owner is added, so two
  /// repositories with the same name can be told apart.
  Map<ResourceId, String> _namesIn(WorkspaceData? data) {
    final taken = {
      for (final project in data?.projects ?? const <ProjectData>[])
        project.project.name.toLowerCase(),
    };
    final names = <ResourceId, String>{};
    for (final resource in _selected.values) {
      if (_existing[resource.id] != null) continue;
      final base = projectNameOf(resource.safeName);
      final parts = resource.safeName.split('/');
      var name = base;
      if (taken.contains(name.toLowerCase()) && parts.length > 1) {
        name = '$base (${parts.first})';
      }
      final owned = name;
      for (var n = 2; taken.contains(name.toLowerCase()); n++) {
        name = '$owned $n';
      }
      taken.add(name.toLowerCase());
      names[resource.id] = name;
    }
    return names;
  }

  bool _matches(Resource resource) => resource.safeName.toLowerCase().contains(
    _search.text.trim().toLowerCase(),
  );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workspaceDataProvider(widget.workspace)).value;
    final connections = [
      for (final connection in data?.connections ?? const <Connection>[])
        if (connection.state == LinkState.connected) connection,
    ];
    if (connections.isEmpty) return const NoConnectionMessage();
    if (_preview) return _previewStep(context);

    final chosen =
        connections.where((c) => c.id == _connection).firstOrNull ??
        connections.first;
    final key = (widget.workspace, chosen.id);
    final found = ref.watch(discoveredProvider(key));
    // The same repository can be visible to several accounts.
    final imported = {
      for (final project in data!.projects)
        for (final environment in project.environments)
          for (final link in environment.links)
            if (link.connection.provider == chosen.provider)
              (link.resource.kind, link.resource.remoteId),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConnectionPills(
          connections: connections,
          value: chosen.id,
          onChanged: (id) => setState(() {
            _connection = id;
            _search.clear();
            _shown = _pageSize;
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncPanel(
          value: found,
          name: 'projects',
          isOffline: isOfflineError(found.error),
          skeleton: const SkeletonRows(),
          isEmpty: (found) => !found.any((r) => _kinds.contains(r.kind)),
          empty: StateMessage(
            icon: LucideIcons.inbox,
            title: 'Nothing to import',
            message:
                '${providerLabel(chosen.provider)} has no projects or '
                'repositories in this account.',
          ),
          onRetry: () => ref.invalidate(discoveredProvider(key)),
          builder: (found) {
            final all = [
              for (final resource in found)
                if (_kinds.contains(resource.kind)) resource,
            ];
            final matching = all.where(_matches).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (all.length > 8) ...[
                  AppSearchField(
                    hint: 'Search ${plural(all.length, 'resource')}...',
                    controller: _search,
                    onChanged: (_) => setState(() => _shown = _pageSize),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (matching.isEmpty)
                  const StateMessage(
                    icon: LucideIcons.searchX,
                    title: 'No matching resources',
                  )
                else
                  AppCard.rows(
                    children: [
                      for (final resource in matching.take(_shown))
                        _option(
                          context,
                          chosen,
                          resource,
                          isImported: imported.contains((
                            resource.kind,
                            resource.remoteId,
                          )),
                        ),
                    ],
                  ),
                if (matching.length > _shown)
                  TextButton(
                    onPressed: () => setState(() => _shown += _pageSize),
                    child: Text('Show more (${matching.length - _shown})'),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xxl),
        FormButtons(
          label: _selected.isEmpty
              ? 'Preview'
              : 'Preview (${_selected.length})',
          onSubmit: _selected.isEmpty
              ? null
              : () => setState(() => _preview = true),
        ),
      ],
    );
  }

  Widget _option(
    BuildContext context,
    Connection connection,
    Resource resource, {
    required bool isImported,
  }) {
    if (isImported) {
      return EntryRow(
        leading: providerIcon(connection.provider, size: 24),
        title: resource.safeName,
        status: 'Imported',
        tone: StatusTone.success,
      );
    }
    final checked = _selected.containsKey(resource.id);
    return MergeSemantics(
      child: Semantics(
        checked: checked,
        child: TapSurface(
          radius: 0,
          onTap: () => setState(() {
            if (_selected.remove(resource.id) == null) {
              _selected[resource.id] = resource;
            }
          }),
          child: EntryRow(
            leading: providerIcon(connection.provider, size: 24),
            title: resource.safeName,
            trailing: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Icon(
                checked ? LucideIcons.squareCheck : LucideIcons.square,
                color: checked ? null : context.colors.secondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _previewStep(BuildContext context) {
    final workspaces = ref.watch(workspacesProvider);
    final data = ref.watch(workspaceDataProvider(_target)).value;
    final names = _namesIn(data);
    final projects = {
      for (final project in data?.active ?? const <ProjectData>[])
        if (project.project.defaultEnvironmentId != null)
          project.project.id: project.project,
    };
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'DevDock creates these projects on this device. Nothing changes at '
          'the provider.',
          style: muted,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (workspaces.length > 1) ...[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Text('Import to', style: context.text.labelLarge),
              AppSelect<WorkspaceId>(
                label: 'Workspace',
                icon: LucideIcons.layers,
                value: _target,
                options: {for (final w in workspaces) w.id: w.name},
                onChanged: _busy
                    ? null
                    : (id) => setState(() {
                        _target = id;
                        _existing.clear();
                      }),
              ),
            ],
          ),
          if (_target != widget.workspace) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('The account is added to that workspace too.', style: muted),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
        AppCard.rows(
          children: [
            for (final resource in _selected.values)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EntryRow(
                    leading: Icon(
                      _existing.containsKey(resource.id)
                          ? LucideIcons.link
                          : LucideIcons.folderPlus,
                    ),
                    title: _existing[resource.id]?.name ?? names[resource.id]!,
                    subtitle:
                        '${_existing.containsKey(resource.id) ? 'Main environment' : 'Production'}'
                        ' • ${roleLabel(roleOfKind(resource.kind))} '
                        '${resource.safeName}',
                  ),
                  if (projects.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: AppSelect<ProjectId?>(
                        label: 'Project for ${resource.safeName}',
                        value: _existing[resource.id]?.id,
                        options: {
                          null: 'New project',
                          for (final project in projects.values)
                            project.id: 'Add to ${project.name}',
                        },
                        onChanged: _busy
                            ? null
                            : (id) => setState(() {
                                if (projects[id] case final project?) {
                                  _existing[resource.id] = project;
                                } else {
                                  _existing.remove(resource.id);
                                }
                              }),
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (_error case final error?) ...[
          const SizedBox(height: AppSpacing.lg),
          InlineNotice(icon: LucideIcons.circleAlert, text: error),
        ],
        const SizedBox(height: AppSpacing.xxl),
        OverflowBar(
          alignment: MainAxisAlignment.end,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: AppSpacing.md,
          overflowSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: _busy ? null : () => setState(() => _preview = false),
              child: const Text('Back'),
            ),
            FilledButton(
              onPressed: _busy || data == null ? null : () => _import(names),
              child: Text('Import ${plural(_selected.length, 'project')}'),
            ),
          ],
        ),
      ],
    );
  }
}
