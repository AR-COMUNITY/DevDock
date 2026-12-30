import 'package:devdock/app/routes.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/timeline.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

(String, StatusTone) _look(ActivityKind kind) => switch (kind) {
  ActivityKind.deployed => ('Succeeded', StatusTone.success),
  ActivityKind.passed => ('Passed', StatusTone.success),
  ActivityKind.building => ('Building', StatusTone.building),
  ActivityKind.failed => ('Failed', StatusTone.error),
  ActivityKind.canceled => ('Canceled', StatusTone.neutral),
  ActivityKind.alert => ('Alert', StatusTone.warning),
  ActivityKind.change => ('Done', StatusTone.success),
};

List<TimelineEntry> timelineEntries(
  BuildContext context,
  WorkspaceId workspace,
  Iterable<ActivityEvent> events,
  TimeFormat time, {
  WorkspaceData? data,
  bool showIcons = true,
  VoidCallback? beforeOpen,
}) => [
  for (final event in events)
    _entry(context, workspace, event, time, data, showIcons, beforeOpen),
];

TimelineEntry _entry(
  BuildContext context,
  WorkspaceId workspace,
  ActivityEvent event,
  TimeFormat time,
  WorkspaceData? data,
  bool showIcon,
  VoidCallback? beforeOpen,
) {
  final (status, tone) = _look(event.kind);
  final location = activityLocation(workspace, event);
  final project = switch (event.projectId) {
    final id? when event.kind.isDeployment => data?.project(id)?.project,
    _ => null,
  };
  return TimelineEntry(
    title: event.title,
    subtitle: event.subtitle,
    time: time.entry(event.time),
    status: status,
    tone: tone,
    icon: !showIcon
        ? null
        : project != null
        ? projectAvatar(project, size: 36)
        : providerIcon(event.provider),
    onTap: location == null
        ? null
        : () {
            beforeOpen?.call();
            context.go(location);
          },
  );
}

/// Entries under a heading per day.
class ActivityByDay extends StatelessWidget {
  const ActivityByDay({
    required this.workspace,
    required this.events,
    required this.time,
    this.data,
    this.page,
    super.key,
  });

  final WorkspaceId workspace;

  /// Set inside an overlay: the overlay closes and this page navigates.
  final BuildContext? page;
  final List<ActivityEvent> events;
  final TimeFormat time;
  final WorkspaceData? data;

  @override
  Widget build(BuildContext context) {
    final days = <String, List<ActivityEvent>>{};
    for (final event in events) {
      (days[time.day(event.time)] ??= []).add(event);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: day, value: events) in days.entries) ...[
          SectionTitle(day),
          const SizedBox(height: AppSpacing.sm),
          ActivityTimeline(
            entries: timelineEntries(
              page ?? context,
              workspace,
              events,
              time,
              data: data,
              beforeOpen: page == null ? null : () => Navigator.pop(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ],
    );
  }
}
