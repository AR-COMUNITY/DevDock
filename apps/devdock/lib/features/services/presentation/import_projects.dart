import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/features/projects/presentation/resource_rows.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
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

  late ConnectionId? _connection = widget.connection;
  final Map<ResourceId, Resource> _selected = {};
  bool _preview = false;
  bool _busy = false;
  String? _error;

  Future<void> _import() async {
    if (_busy) return;
    setState(() => _busy = true);
    final projects = ref.read(projectRepositoryProvider);
    final resources = ref.read(resourceRepositoryProvider);
    var count = 0;
    try {
      for (final resource in _selected.values) {
        // Another window or a double tap may have been faster.
        if ((await resources.projectsUsing(resource.id))
            .any((p) => p.workspaceId == widget.workspace)) {
          continue;
        }
        final name = projectNameOf(resource.safeName);
        final colors = projectColors.keys.toList();
        final project = await projects.create(
          widget.workspace,
          name: name,
          iconKey: InitialsAvatar.initialsOf(name),
          color: colors[count % colors.length],
        );
        await resources.bind(
          Binding(
            environmentId: project.defaultEnvironmentId!,
            resourceId: resource.id,
            role: roleOfKind(resource.kind),
          ),
        );
        count++;
      }
      ref.read(syncProvider(widget.workspace).notifier).refresh().ignore();
      if (mounted) Navigator.pop(context, count);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = storageMessage(e);
      });
    }
  }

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
    final imported = {
      for (final project in data!.projects)
        for (final environment in project.environments)
          for (final link in environment.links) link.resource.id,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConnectionPills(
          connections: connections,
          value: chosen.id,
          onChanged: (id) => setState(() => _connection = id),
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
          builder: (found) => AppCard.rows(
            children: [
              for (final resource in found)
                if (_kinds.contains(resource.kind))
                  _option(
                    context,
                    chosen,
                    resource,
                    isImported: imported.contains(resource.id),
                  ),
            ],
          ),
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

  Widget _previewStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'DevDock creates these projects on this device. Nothing changes at '
        'the provider.',
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.secondary,
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppCard.rows(
        children: [
          for (final resource in _selected.values)
            EntryRow(
              leading: const Icon(LucideIcons.folderPlus),
              title: projectNameOf(resource.safeName),
              subtitle:
                  'Production • ${roleLabel(roleOfKind(resource.kind))} '
                  '${resource.safeName}',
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
            onPressed: _busy ? null : _import,
            child: Text('Import ${plural(_selected.length, 'project')}'),
          ),
        ],
      ),
    ],
  );
}
