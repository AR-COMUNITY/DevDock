import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock/ui/widgets/provider_mark.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

const _trend = <double>[
  41, 40, 42, 41, 43, 42, 41, 44, 42, 41, 43, 45, 43, 42, 51, 44, 42, 43, //
];

/// Sample projects. Names and text follow `fixtures/demo.json`.
List<ProjectSummary> catalogProjects({double avatarSize = 48}) {
  Widget avatar(int color, {String? letters, IconData? icon}) => ProjectAvatar(
    color: Color(color),
    letters: letters,
    icon: icon,
    size: avatarSize,
  );
  return [
    ProjectSummary(
      name: 'Aoyami',
      domain: 'aoyami.dev',
      avatar: avatar(0xFFC4B5FD, letters: 'A'),
      status: 'Ready',
      tone: StatusTone.success,
      repository: 'aoyami/aoyami',
      branch: 'main',
      message: 'Update landing and docs',
      updated: '2 min ago',
      provider: ProviderKind.vercel,
      buildSeconds: _trend,
      pinned: true,
    ),
    ProjectSummary(
      name: 'SnapVolt',
      domain: 'snapvolt.app',
      avatar: avatar(0xFFFDE047, icon: Icons.bolt_rounded),
      status: 'Ready',
      tone: StatusTone.success,
      repository: 'arifzyn/snapvolt',
      branch: 'main',
      message: 'Improve performance and cache',
      updated: '6 min ago',
      provider: ProviderKind.cloudflare,
      buildSeconds: _trend.reversed.toList(),
    ),
    ProjectSummary(
      name: 'AR API',
      domain: 'api.arifzyn.my.id',
      avatar: avatar(0xFFB4B4B8, icon: LucideIcons.codeXml),
      status: 'Building',
      tone: StatusTone.building,
      repository: 'arifzyn/ar-api',
      branch: 'main',
      message: 'Build Docker image and deploy',
      updated: '3 min ago',
      provider: ProviderKind.github,
      buildSeconds: _trend,
    ),
    ProjectSummary(
      name: 'Youra',
      domain: 'youra.site',
      avatar: avatar(0xFF86EFAC, icon: Icons.play_arrow_rounded),
      status: 'Failed',
      tone: StatusTone.error,
      repository: 'arifzyn/youra',
      branch: 'main',
      message: 'Fix deployment error on build',
      updated: '11 min ago',
      provider: ProviderKind.vercel,
      buildSeconds: _trend,
    ),
    // Edge cases: very long names, and a project without any provider.
    ProjectSummary(
      name: 'Internal observability dashboard',
      domain: 'dashboard.internal-observability.example.com',
      avatar: avatar(0xFF7DD3FC, icon: LucideIcons.captions),
      status: 'Stale',
      tone: StatusTone.neutral,
      repository: 'a-very-long-organization/an-even-longer-repository-name',
      branch: 'feature/rewrite-the-entire-ingestion-pipeline',
      message: 'Rewrite the ingestion pipeline and remove the old collector',
      updated: '3 days ago',
      provider: ProviderKind.supabase,
      buildSeconds: _trend,
    ),
    ProjectSummary(
      name: 'Notes',
      avatar: avatar(0xFFFFFFFF, letters: 'N'),
      status: 'No deployment',
      tone: StatusTone.neutral,
    ),
  ];
}
