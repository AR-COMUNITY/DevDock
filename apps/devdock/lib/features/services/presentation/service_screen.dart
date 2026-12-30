import 'package:devdock/app/providers.dart';
import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/project_actions.dart';
import 'package:devdock/features/projects/presentation/resource_rows.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/features/services/presentation/connect_service.dart';
import 'package:devdock/features/services/presentation/import_projects.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/detail_bar.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// One connected account and what it holds.
class ServiceScreen extends ConsumerWidget {
  const ServiceScreen(this.workspace, this.id, {super.key});

  final WorkspaceId workspace;
  final ConnectionId id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider(workspace));
    final compact = isCompact(context);
    final parent = sectionLocation(workspace, AppSection.services);
    final connection = data.value?.connections
        .where((c) => c.id == id)
        .firstOrNull;
    if (connection == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) DetailBar(parent: parent),
          Expanded(
            child: PageScroll.children(
              children: [
                AsyncPanel(
                  value: data,
                  name: 'services',
                  skeleton: const SkeletonRows(),
                  onRetry: () =>
                      ref.invalidate(workspaceDataProvider(workspace)),
                  builder: (_) => StateMessage(
                    icon: LucideIcons.plug,
                    title: 'Service not found',
                    message: 'It is not connected to this workspace.',
                    action: FilledButton(
                      onPressed: () => context.go(parent),
                      child: const Text('All services'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final isConnected = connection.state == LinkState.connected;
    final (status, tone) = linkLook(connection.state);
    final menu = [
      if (isConnected)
        AppMenuItem(
          label: 'Disconnect',
          icon: LucideIcons.unplug,
          destructive: true,
          onSelected: () => _disconnect(context, ref, connection),
        ),
      AppMenuItem(
        label: 'Remove from workspace',
        icon: LucideIcons.trash2,
        destructive: true,
        onSelected: () => _remove(context, ref, connection),
      ),
    ];
    final Widget action = isConnected
        ? OutlinedButton.icon(
            onPressed: () =>
                showImportProjects(context, workspace, connection: id),
            icon: const Icon(LucideIcons.download),
            label: const Text('Import projects'),
          )
        : FilledButton.icon(
            onPressed: () =>
                showConnectService(context, workspace, reconnect: connection),
            icon: const Icon(LucideIcons.plug),
            label: const Text('Reconnect'),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact)
          DetailBar(
            parent: parent,
            menu: AppOverflowMenu(
              label: 'Actions for ${providerLabel(connection.provider)}',
              vertical: true,
              items: menu,
            ),
          ),
        Expanded(
          child: PageScroll.children(
            memory: '${workspace.value}/services/${id.value}',
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.lg,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      providerIcon(connection.provider, size: 48),
                      const SizedBox(width: AppSpacing.lg),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                providerLabel(connection.provider),
                                style: compact
                                    ? context.text.headlineSmall
                                    : context.text.headlineMedium,
                              ),
                            ),
                            Text(
                              connection.label,
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Flexible(
                        child: StatusBadge(
                          label: status,
                          tone: tone,
                          contained: true,
                        ),
                      ),
                    ],
                  ),
                  if (!compact)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        action,
                        const SizedBox(width: AppSpacing.sm),
                        AppOverflowMenu(
                          label:
                              'Actions for '
                              '${providerLabel(connection.provider)}',
                          items: menu,
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              _ServiceResources(workspace, connection, data.requireValue),
              if (compact) ...[const SizedBox(height: AppSpacing.xxl), action],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _disconnect(
    BuildContext context,
    WidgetRef ref,
    Connection connection,
  ) async {
    final connections = ref.read(connectionRepositoryProvider);
    final projects = await connections.projectsUsing(connection.id);
    if (!context.mounted) return;
    final names = [for (final project in projects) project.name].join(', ');
    final confirmed = await showConfirm(
      context,
      title: 'Disconnect ${connection.label}?',
      message:
          'DevDock forgets the access to this account on this device. '
          '${names.isEmpty ? '' : 'Used by $names. '}'
          'Projects and links stay, and nothing changes at '
          '${providerLabel(connection.provider)}.',
      confirmLabel: 'Disconnect',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await connections.disconnect(connection.id);
    } on VaultException {
      if (context.mounted) {
        showMessage(
          context,
          'The secret could not be deleted, so nothing was changed.',
        );
      }
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Connection connection,
  ) async {
    final connections = ref.read(connectionRepositoryProvider);
    final users = [
      for (final project in await connections.projectsUsing(connection.id))
        if (project.workspaceId == workspace) project.name,
    ];
    if (!context.mounted) return;
    if (users.isNotEmpty) {
      showMessage(
        context,
        'Still used by ${users.join(', ')}. Unlink it there first.',
      );
      return;
    }
    final confirmed = await showConfirm(
      context,
      title: 'Remove ${connection.label}?',
      message:
          'The account disappears from this workspace only. Disconnect it to '
          'delete its access from this device.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    context.go(sectionLocation(workspace, AppSection.services));
    await runLocal(
      context,
      () => connections.removeFrom(workspace, connection.id),
    );
  }
}

class _ServiceResources extends ConsumerWidget {
  const _ServiceResources(this.workspace, this.connection, this.data);

  final WorkspaceId workspace;
  final Connection connection;
  final WorkspaceData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (workspace, connection.id);
    // Without access, what is known on this device is all there is.
    final fromDevice = ref.watch(knownResourcesProvider(connection.id));
    final discovered = connection.state == LinkState.connected
        ? ref.watch(discoveredProvider(key))
        : fromDevice;
    final offline = isOfflineError(discovered.error);
    final resources = offline ? fromDevice : discovered;

    final users = <ResourceId, Set<String>>{};
    for (final project in data.projects) {
      for (final environment in project.environments) {
        for (final link in environment.links) {
          (users[link.resource.id] ??= {}).add(project.project.name);
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Resources',
          trailing: resources.hasValue
              ? plural(resources.requireValue.length, 'resource')
              : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncPanel(
          value: resources,
          name: 'resources',
          isOffline: offline,
          skeleton: const SkeletonRows(),
          isEmpty: (resources) => resources.isEmpty,
          onRetry: () => ref.invalidate(discoveredProvider(key)),
          builder: (resources) => AppCard.rows(
            children: [
              for (final resource in resources)
                EntryRow(
                  leading: providerIcon(connection.provider, size: 24),
                  title: resource.safeName,
                  subtitle: [
                    roleLabel(roleOfKind(resource.kind)),
                    users[resource.id]?.join(', ') ?? 'Not linked',
                  ].join(' • '),
                  onTap: resource.kind == 'zone'
                      ? () => context.go(
                          zoneLocation(workspace, connection.id, resource.id),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
