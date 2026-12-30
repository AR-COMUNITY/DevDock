import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/common/offline_notice.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/features/services/presentation/connect_service.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen(this.workspace, {super.key});

  final WorkspaceId workspace;

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Connection connection) {
    final words = _search.text.trim().toLowerCase();
    return [
      providerLabel(connection.provider),
      connection.label,
    ].any((text) => text.toLowerCase().contains(words));
  }

  @override
  Widget build(BuildContext context) {
    final workspace = widget.workspace;
    final data = ref.watch(workspaceDataProvider(workspace));
    final compact = isCompact(context);
    final connect = FilledButton.icon(
      onPressed: () => showConnectService(context, workspace),
      icon: const Icon(LucideIcons.plus),
      label: const Text('Connect service'),
    );
    return PageScroll.children(
      memory: '${workspace.value}/services',
      onRefresh: ref.read(syncProvider(workspace).notifier).refresh,
      children: [
        PageHeader(
          title: AppSection.services.title,
          subtitle: AppSection.services.subtitle,
          actions: [if (!compact) connect],
        ),
        SizedBox(height: compact ? AppSpacing.xl : AppSpacing.xxl),
        OfflineNotice(workspace),
        AppSearchField(
          hint: 'Search services...',
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.xxl),
        AsyncPanel(
          value: data,
          name: 'services',
          skeleton: const SkeletonRows(count: 5),
          onRetry: () => ref.invalidate(workspaceDataProvider(workspace)),
          isEmpty: (data) => data.connections.isEmpty,
          empty: const StateMessage(
            icon: LucideIcons.plug,
            title: 'No services yet',
            message: 'Connect one to see its projects, DNS and deployments.',
          ),
          builder: (data) {
            final shown = data.connections.where(_matches).toList();
            if (shown.isEmpty) {
              return StateMessage(
                icon: LucideIcons.searchX,
                title: 'No matching services',
                action: OutlinedButton(
                  onPressed: () => setState(_search.clear),
                  child: const Text('Clear search'),
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  'Connected',
                  trailing: plural(
                    shown.where((c) => c.state == LinkState.connected).length,
                    'service',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard.rows(
                  children: [
                    for (final connection in shown) _row(context, connection),
                  ],
                ),
              ],
            );
          },
        ),
        if (compact) ...[const SizedBox(height: AppSpacing.xxxl), connect],
      ],
    );
  }

  Widget _row(BuildContext context, Connection connection) {
    final (status, tone) = linkLook(connection.state);
    return EntryRow(
      leading: providerIcon(connection.provider, size: 32),
      title: providerLabel(connection.provider),
      subtitle: connection.label,
      status: status,
      tone: tone,
      onTap: () => context.go(serviceLocation(widget.workspace, connection.id)),
    );
  }
}
