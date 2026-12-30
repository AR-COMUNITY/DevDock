import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/activity/presentation/activity_list.dart';
import 'package:devdock/features/common/offline_notice.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

enum _Kind {
  all('All'),
  deployments('Deployments'),
  alerts('Alerts');

  const _Kind(this.label);

  final String label;

  bool matches(ActivityEvent event) => switch (this) {
    all => true,
    deployments => event.kind.isDeployment,
    alerts => event.kind.isAlert,
  };
}

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen(this.workspace, {super.key});

  final WorkspaceId workspace;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  _Kind _kind = _Kind.all;

  /// Empty shows every project.
  String _project = '';

  Future<void> _chooseProject(WorkspaceData data) async {
    final chosen = await showChoice<String>(
      context,
      title: 'Filter by project',
      value: _project,
      options: {
        '': 'All projects',
        for (final project in data.active)
          project.project.id.value: project.project.name,
      },
    );
    if (chosen != null && mounted) setState(() => _project = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(activityProvider(widget.workspace));
    final data = ref.watch(workspaceDataProvider(widget.workspace)).value;
    final time = watchTime(ref);
    final project = _project.isEmpty
        ? null
        : data?.project(ProjectId(_project))?.project;
    return PageScroll.children(
      memory: '${widget.workspace.value}/activity',
      onRefresh: ref.read(syncProvider(widget.workspace).notifier).refresh,
      children: [
        PageHeader(
          title: AppSection.activity.title,
          subtitle: AppSection.activity.subtitle,
          actions: [
            AppIconButton(
              icon: LucideIcons.listFilter,
              label: 'Filter by project',
              isToggled: project != null,
              onPressed: data == null ? null : () => _chooseProject(data),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        OfflineNotice(widget.workspace),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            for (final kind in _Kind.values)
              FilterPill(
                label: kind.label,
                selected: kind == _kind,
                onTap: () => setState(() => _kind = kind),
              ),
            if (project != null)
              FilterPill(
                label: project.name,
                selected: true,
                onTap: () => _chooseProject(data!),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        AsyncPanel(
          value: events,
          name: 'activity',
          skeleton: const SkeletonRows(),
          onRetry: () => ref.invalidate(activityProvider(widget.workspace)),
          builder: (events) {
            final shown = [
              for (final event in events)
                if (_kind.matches(event) &&
                    (project == null || event.projectId == project.id))
                  event,
            ];
            if (shown.isEmpty) {
              final filtered = _kind != _Kind.all || project != null;
              return StateMessage(
                icon: LucideIcons.activity,
                title: filtered ? 'No matching activity' : 'No activity yet',
                action: !filtered
                    ? null
                    : OutlinedButton(
                        onPressed: () => setState(() {
                          _kind = _Kind.all;
                          _project = '';
                        }),
                        child: const Text('Clear filters'),
                      ),
              );
            }
            return ActivityByDay(
              workspace: widget.workspace,
              events: shown,
              time: time,
              data: data,
            );
          },
        ),
      ],
    );
  }
}

/// Alerts of the workspace, opened from the bell.
Future<void> showNotifications(BuildContext context, WorkspaceId workspace) =>
    showAppOverlay<void>(
      context,
      title: 'Notifications',
      builder: (_) => _Notifications(workspace, context),
    );

class _Notifications extends ConsumerWidget {
  const _Notifications(this.workspace, this.page);

  final WorkspaceId workspace;

  /// Outlives the overlay, so it can open the entry.
  final BuildContext page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = [
      for (final event
          in ref.watch(activityProvider(workspace)).value ??
              const <ActivityEvent>[])
        if (event.kind.isAlert) event,
    ];
    if (alerts.isEmpty) {
      return const StateMessage(
        icon: LucideIcons.bell,
        title: 'No notifications',
      );
    }
    return ActivityByDay(
      workspace: workspace,
      events: alerts.take(20).toList(),
      time: watchTime(ref),
      data: ref.watch(workspaceDataProvider(workspace)).value,
      page: page,
    );
  }
}
