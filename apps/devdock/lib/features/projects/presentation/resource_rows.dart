import 'package:devdock/app/routes.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/project_actions.dart';
import 'package:devdock/features/projects/presentation/project_scope.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// One linked resource with its current status.
class ResourceRow extends ConsumerWidget {
  const ResourceRow(this.scope, this.link, {this.showMenu = false, super.key});

  final ProjectScope scope;
  final ResourceLink link;

  /// Three dots instead of the arrow.
  final bool showMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resource = link.resource;
    final provider = providerLabel(link.connection.provider);
    final (
      String status,
      StatusTone tone,
    ) = link.connection.state != LinkState.connected
        ? linkLook(link.connection.state)
        : switch (ref.watch(
            resourceStatusProvider(remoteKey(scope.workspace, resource)),
          )) {
            AsyncValue(:final value?) => (
              resourceStatusLabel(resource.kind, value.value),
              value.isOffline ? StatusTone.neutral : statusLook(value.value).$2,
            ),
            AsyncValue(isLoading: true) => ('Checking', StatusTone.neutral),
            AsyncValue(error: ProviderFailure(:final kind))
                when deniedLabel(kind) != null =>
              (deniedLabel(kind)!, StatusTone.warning),
            _ => ('Unknown', StatusTone.neutral),
          };
    void open() => context.go(resourceLocation(scope.workspace, resource)!);
    return EntryRow(
      leading: providerIcon(link.connection.provider),
      title: roleLabel(link.role),
      subtitle: '$provider • ${resource.safeName}',
      status: status,
      tone: tone,
      onTap: open,
      trailing: !showMenu
          ? null
          : AppOverflowMenu(
              label: 'Actions for ${resource.safeName}',
              items: [
                AppMenuItem(
                  label: 'Open',
                  icon: LucideIcons.arrowRight,
                  onSelected: open,
                ),
                AppMenuItem(
                  label: 'Unlink',
                  icon: LucideIcons.unlink,
                  destructive: true,
                  onSelected: () => unlinkResource(context, ref, scope, link),
                ),
              ],
            ),
    );
  }
}

/// Removes only the local link, in one environment.
Future<void> unlinkResource(
  BuildContext context,
  WidgetRef ref,
  ProjectScope scope,
  ResourceLink link,
) async {
  final resources = ref.read(resourceRepositoryProvider);
  final others = [
    for (final project in await resources.projectsUsing(link.resource.id))
      if (project.id != scope.project.id) project.name,
  ];
  if (!context.mounted) return;
  final confirmed = await showConfirm(
    context,
    title: 'Unlink ${link.resource.safeName}?',
    message:
        'Removes it from ${scope.project.name} • ${scope.environment.name} in '
        'DevDock. Nothing is deleted at '
        '${providerLabel(link.connection.provider)}.'
        '${others.isEmpty ? '' : ' ${others.join(', ')} '
                  '${others.length == 1 ? 'keeps' : 'keep'} the link.'}',
    confirmLabel: 'Unlink',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final done = await runLocal(context, () => resources.unbind(link.binding));
  if (done && context.mounted) {
    showMessage(context, '${link.resource.safeName} unlinked');
  }
}

/// Links something from a connected account to the environment.
Future<void> showAddResource(BuildContext context, ProjectScope scope) =>
    showAppOverlay<void>(
      context,
      title: 'Add resource',
      builder: (_) => _AddResource(scope),
    );

/// Reads what an account offers and remembers it on this device.
final discoveredProvider = FutureProvider.autoDispose
    .family<List<Resource>, (WorkspaceId, ConnectionId)>((ref, key) async {
      final (workspace, id) = key;
      final repository = ref.watch(resourceRepositoryProvider);
      final found = await ref
          .read(remoteProvider)
          .discover(workspace, ref.watch(connectionProvider(key)));
      await repository.upsertAll(id, found);
      final seen = {for (final r in found) (r.kind, r.remoteId)};
      return [
        for (final resource in await repository.of(id))
          if (seen.contains((resource.kind, resource.remoteId))) resource,
      ];
    });

/// Shown when no account can be used.
class NoConnectionMessage extends StatelessWidget {
  const NoConnectionMessage({super.key});

  @override
  Widget build(BuildContext context) => const StateMessage(
    icon: LucideIcons.plug,
    title: 'No connected services',
    message: 'Connect a service first. You find it under Services.',
  );
}

/// Pills to choose one of the connected accounts.
class ConnectionPills extends StatelessWidget {
  const ConnectionPills({
    required this.connections,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<Connection> connections;
  final ConnectionId value;
  final ValueChanged<ConnectionId> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      for (final connection in connections)
        FilterPill(
          label: '${providerLabel(connection.provider)} • ${connection.label}',
          selected: connection.id == value,
          onTap: () => onChanged(connection.id),
        ),
    ],
  );
}

class _AddResource extends ConsumerStatefulWidget {
  const _AddResource(this.scope);

  final ProjectScope scope;

  @override
  ConsumerState<_AddResource> createState() => _AddResourceState();
}

class _AddResourceState extends ConsumerState<_AddResource> {
  ConnectionId? _chosen;

  ProjectScope get _scope => widget.scope;

  Future<void> _link(Resource resource) async {
    final linked = await runLocal(
      context,
      () => ref
          .read(resourceRepositoryProvider)
          .bind(
            Binding(
              environmentId: _scope.environment.id,
              resourceId: resource.id,
              role: roleOfKind(resource.kind),
            ),
          ),
    );
    if (!linked || !mounted) return;
    ref.read(syncProvider(_scope.workspace).notifier).refresh().ignore();
    showMessage(context, '${resource.safeName} linked');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workspaceDataProvider(_scope.workspace)).value;
    final connections = [
      for (final connection in data?.connections ?? const <Connection>[])
        if (connection.state == LinkState.connected) connection,
    ];
    if (connections.isEmpty) return const NoConnectionMessage();
    final chosen = _chosen ?? connections.first.id;
    final key = (_scope.workspace, chosen);
    final found = ref.watch(discoveredProvider(key));
    final linked = {
      for (final link
          in data
                  ?.project(_scope.project.id)
                  ?.environment(_scope.environment.id)
                  ?.links ??
              const <ResourceLink>[])
        link.resource.id,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Link to ${_scope.project.name} • ${_scope.environment.name}.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.secondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ConnectionPills(
          connections: connections,
          value: chosen,
          onChanged: (id) => setState(() => _chosen = id),
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncPanel(
          value: found,
          name: 'resources',
          isOffline: isOfflineError(found.error),
          skeleton: const SkeletonRows(),
          isEmpty: (found) => found.isEmpty,
          onRetry: () => ref.invalidate(discoveredProvider(key)),
          builder: (found) => AppCard.rows(
            children: [
              for (final resource in found)
                EntryRow(
                  leading: providerIcon(
                    connections.firstWhere((c) => c.id == chosen).provider,
                    size: 24,
                  ),
                  title: resource.safeName,
                  subtitle: roleLabel(roleOfKind(resource.kind)),
                  status: linked.contains(resource.id) ? 'Linked' : null,
                  tone: StatusTone.success,
                  showChevron: false,
                  onTap: linked.contains(resource.id)
                      ? null
                      : () => _link(resource),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
