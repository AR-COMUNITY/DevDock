import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/activity/presentation/activity_list.dart';
import 'package:devdock/features/common/offline_notice.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/project_form.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock/ui/widgets/timeline.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen(this.workspace, {super.key});

  final WorkspaceId workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider(workspace));
    final compact = isCompact(context);
    final add = FilledButton.icon(
      onPressed: () => showNewProject(context, workspace),
      icon: const Icon(LucideIcons.plus),
      label: const Text('Add project'),
    );
    return PageScroll.children(
      memory: '${workspace.value}/home',
      onRefresh: ref.read(syncProvider(workspace).notifier).refresh,
      children: [
        PageHeader(
          title: AppSection.home.title,
          subtitle: AppSection.home.subtitle,
          actions: [if (!compact) add],
        ),
        const SizedBox(height: AppSpacing.xxl),
        OfflineNotice(workspace),
        AsyncPanel(
          value: data,
          name: 'projects',
          skeleton: const SkeletonRows(),
          onRetry: () => ref.invalidate(workspaceDataProvider(workspace)),
          builder: (data) => _Content(workspace, data),
        ),
        if (compact) ...[const SizedBox(height: AppSpacing.xl), add],
      ],
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content(this.workspace, this.data);

  final WorkspaceId workspace;
  final WorkspaceData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(AppSection section) =>
        context.go(sectionLocation(workspace, section));
    Widget stat(AppSection section, IconData icon, int count) => MergeSemantics(
      child: Semantics(
        button: true,
        child: AppCard(
          onTap: () => open(section),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 28),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.label, style: context.text.bodyMedium),
                    Text('$count', style: context.text.headlineMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final pinned = [
      for (final project in data.active)
        if (project.project.pinned) project,
    ];
    final pinnedPanel = _section(
      'Pinned projects',
      action: TextButton.icon(
        onPressed: () => open(AppSection.projects),
        iconAlignment: IconAlignment.end,
        icon: const Icon(LucideIcons.arrowRight, size: 18),
        label: const Text('See all'),
      ),
      child: pinned.isEmpty
          ? StateMessage(
              icon: LucideIcons.star,
              title: data.active.isEmpty
                  ? 'No projects yet'
                  : 'No pinned projects',
              message: data.active.isEmpty
                  ? 'Create one, or import it from a connected service.'
                  : 'Pin a project with its star to see it here.',
            )
          : AppCard.rows(
              children: [
                for (final project in pinned) _PinnedRow(workspace, project),
              ],
            ),
    );

    final events = ref.watch(activityProvider(workspace)).value ?? const [];
    final activityPanel = _section(
      'Recent activity',
      child: events.isEmpty
          ? const StateMessage(
              icon: LucideIcons.activity,
              title: 'No activity yet',
            )
          : ActivityTimeline(
              entries: timelineEntries(
                context,
                workspace,
                events.take(3),
                watchTime(ref),
                showIcons: false,
              ),
            ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final sideBySide = constraints.maxWidth / scale >= 760;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: stat(
                      AppSection.projects,
                      LucideIcons.layers,
                      data.active.length,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: stat(
                      AppSection.services,
                      LucideIcons.box,
                      data.connections.length,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (sideBySide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: pinnedPanel),
                  const SizedBox(width: AppSpacing.xxxl),
                  Expanded(child: activityPanel),
                ],
              )
            else ...[
              pinnedPanel,
              const SizedBox(height: AppSpacing.lg),
              activityPanel,
            ],
          ],
        );
      },
    );
  }

  Widget _section(String title, {required Widget child, Widget? action}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The height of a button, so headings align with and without one.
          SectionTitle(title, action: action ?? const SizedBox(height: 48)),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      );
}

class _PinnedRow extends StatelessWidget {
  const _PinnedRow(this.workspace, this.data);

  final WorkspaceId workspace;
  final ProjectData data;

  @override
  Widget build(BuildContext context) {
    final main = data.main;
    final (status, tone) = statusLook(main?.latest?.status);
    final location = defaultProjectLocation(workspace, data);
    final providers = {
      for (final link in main?.links ?? const <ResourceLink>[])
        link.connection.provider,
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: TapSurface(
          radius: 0,
          onTap: location == null ? null : () => context.go(location),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                projectAvatar(data.project),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            data.project.name,
                            style: context.text.titleSmall,
                          ),
                          StatusBadge(
                            label: main?.environment.name ?? status,
                            semanticsLabel: [
                              ?main?.environment.name,
                              status,
                            ].join(', '),
                            tone: tone,
                            style: context.text.bodyMedium?.copyWith(
                              color: context.colors.secondary,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (final provider in providers)
                            providerIcon(provider, size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(LucideIcons.chevronRight, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
