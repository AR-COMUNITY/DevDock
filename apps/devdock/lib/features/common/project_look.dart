import 'package:devdock/app/providers.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock/ui/widgets/provider_mark.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Watches the time, so labels stay correct while the screen is open.
TimeFormat watchTime(WidgetRef ref) => TimeFormat(
  ref.watch(nowProvider),
  offset: ref.watch(appEnvironmentProvider).utcOffset,
);

/// Icons a project can have besides letters, by saved key.
const projectIcons = <String, IconData>{
  'zap': Icons.bolt_rounded,
  'code': LucideIcons.codeXml,
  'play': Icons.play_arrow_rounded,
  'captions': LucideIcons.captions,
  'globe': LucideIcons.globe,
  'server': LucideIcons.server,
  'database': LucideIcons.database,
  'box': LucideIcons.box,
};

const projectColors = <int, String>{
  0xFFC4B5FD: 'Violet',
  0xFFFDE047: 'Yellow',
  0xFFB4B4B8: 'Gray',
  0xFF86EFAC: 'Green',
  0xFF7DD3FC: 'Blue',
  0xFFFFFFFF: 'White',
  0xFFFDA4AF: 'Pink',
  0xFFFDBA74: 'Orange',
};

Widget projectAvatar(Project project, {double size = 48}) => ProjectAvatar(
  color: Color(project.color),
  icon: projectIcons[project.iconKey],
  letters: projectIcons.containsKey(project.iconKey)
      ? null
      : InitialsAvatar.initialsOf(project.iconKey),
  size: size,
);

(String, StatusTone) statusLook(RemoteStatus? status) => switch (status) {
  RemoteStatus.ready => ('Ready', StatusTone.success),
  RemoteStatus.passed => ('CI passed', StatusTone.success),
  RemoteStatus.building => ('Building', StatusTone.building),
  RemoteStatus.failed => ('Failed', StatusTone.error),
  RemoteStatus.canceled => ('Canceled', StatusTone.neutral),
  RemoteStatus.unknown => ('Unknown', StatusTone.neutral),
  null => ('No deployment', StatusTone.neutral),
};

/// Why a resource cannot be read, when asking again does not help.
String? deniedLabel(ProviderErrorKind? kind) => switch (kind) {
  ProviderErrorKind.forbidden => 'No access',
  // GitHub also answers this when a token may not see a repository.
  ProviderErrorKind.notFound => 'Not found',
  _ => null,
};

ProviderKind? providerKind(String? id) => switch (id) {
  'github' => ProviderKind.github,
  'vercel' => ProviderKind.vercel,
  'cloudflare' => ProviderKind.cloudflare,
  'supabase' => ProviderKind.supabase,
  'ssh' => ProviderKind.server,
  _ => null,
};

String providerLabel(String id) => providerKind(id)?.label ?? id;

Widget providerIcon(String? id, {double size = 28}) =>
    switch (providerKind(id)) {
      final kind? => ProviderMark(kind, size: size),
      null => Icon(LucideIcons.plug, size: size),
    };

(String, StatusTone) linkLook(LinkState state) => switch (state) {
  LinkState.connected => ('Connected', StatusTone.success),
  LinkState.needsRelink => ('Reconnect', StatusTone.warning),
  LinkState.disconnected => ('Disconnected', StatusTone.neutral),
};

/// What a linked resource is for the project.
String roleLabel(String role) => switch (role) {
  'hosting' => 'Frontend',
  'dns' => 'DNS',
  'database' => 'Database',
  'source' => 'Repository',
  'server' => 'Backend VPS',
  _ => role,
};

String roleOfKind(String kind) => switch (kind) {
  'project' => 'hosting',
  'zone' => 'dns',
  'repository' => 'source',
  _ => kind,
};

/// A healthy resource is named after what it is.
String resourceStatusLabel(String kind, RemoteStatus status) =>
    status != RemoteStatus.ready
    ? statusLook(status).$1
    : switch (kind) {
        'zone' => 'Active',
        'database' => 'Healthy',
        'repository' => 'Connected',
        'server' => 'Online',
        _ => 'Ready',
      };

ProjectSummary projectSummary(
  ProjectData data,
  TimeFormat time, {
  double avatarSize = 48,
  ProviderErrorKind? denied,
}) {
  final main = data.main;
  final latest = main?.latest;
  // An old status would look as if it was still true.
  final (status, tone) = switch (deniedLabel(denied)) {
    final label? => (label, StatusTone.warning),
    null when latest == null && main?.buildLink?.role == 'source' => (
      'No CI runs',
      StatusTone.neutral,
    ),
    null => statusLook(latest?.status),
  };
  return ProjectSummary(
    name: data.project.name,
    avatar: projectAvatar(data.project, size: avatarSize),
    status: status,
    tone: tone,
    domain: data.project.domain,
    repository: main?.linkOf('source')?.resource.safeName,
    branch: latest?.ref,
    message: latest?.message,
    updated: latest == null ? null : time.ago(latest.startedAt),
    provider: providerKind(main?.buildLink?.connection.provider),
    buildSeconds: [
      for (final build
          in main?.builds.take(20).toList().reversed ?? const <Deployment>[])
        if (build.duration case final duration?) duration.inMilliseconds / 1000,
    ],
    pinned: data.project.pinned,
  );
}
