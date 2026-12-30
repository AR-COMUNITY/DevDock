import 'package:devdock/app/providers.dart';
import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/app/shell/quick_search.dart';
import 'package:devdock/features/activity/presentation/activity_screen.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class CompactHeader extends StatelessWidget {
  const CompactHeader({
    required this.workspace,
    required this.section,
    super.key,
  });

  final WorkspaceId workspace;
  final AppSection section;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.sm,
      AppSpacing.sm,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          const Expanded(
            child: Align(alignment: Alignment.centerLeft, child: BrandMark()),
          ),
          const DemoIndicator(),
          // The references leave the bell out of Activity and Settings.
          if (section != AppSection.activity && section != AppSection.settings)
            NotificationsButton(workspace)
          else
            const SizedBox(width: AppSpacing.sm),
        ],
      ),
    ),
  );
}

class WideHeader extends StatelessWidget {
  const WideHeader({
    required this.workspace,
    required this.section,
    required this.parameters,
    required this.onSearch,
    required this.onSettings,
    super.key,
  });

  final Workspace workspace;
  final AppSection section;
  final Map<String, String> parameters;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final roomy = constraints.maxWidth >= 720;
      return Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: EdgeInsets.symmetric(
          horizontal: roomy ? AppSpacing.xxxl : AppSpacing.xxl,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.border)),
        ),
        child: Row(
          children: [
            Expanded(child: _Breadcrumbs(workspace, section, parameters)),
            const DemoIndicator(),
            const SizedBox(width: AppSpacing.md),
            if (roomy)
              SizedBox(width: 272, child: QuickSearchButton(onTap: onSearch))
            else
              AppIconButton(
                icon: LucideIcons.search,
                label: 'Search',
                onPressed: onSearch,
              ),
            const SizedBox(width: AppSpacing.sm),
            NotificationsButton(workspace.id),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              tooltip: 'Open settings',
              padding: EdgeInsets.zero,
              onPressed: onSettings,
              icon: InitialsAvatar(workspace.name, round: true),
            ),
          ],
        ),
      );
    },
  );
}

/// The way to the open page. Every step but the last leads back to it.
class _Breadcrumbs extends ConsumerWidget {
  const _Breadcrumbs(this.workspace, this.section, this.parameters);

  final Workspace workspace;
  final AppSection section;
  final Map<String, String> parameters;

  List<(String, String?)> _crumbs(WidgetRef ref) {
    final id = workspace.id;
    final root = (section.label, sectionLocation(id, section));
    final WorkspaceData? data = parameters.length > 1
        ? ref.watch(workspaceDataProvider(id)).value
        : null;
    if (parameters['pid'] case final project?) {
      final name = data?.project(ProjectId(project))?.project.name;
      return [root, (name ?? 'Project', null)];
    }
    if (parameters['cid'] case final value?) {
      final connection = ConnectionId(value);
      final provider = data?.connections
          .where((c) => c.id == connection)
          .firstOrNull
          ?.provider;
      final zone = parameters['zone'];
      return [
        root,
        (
          provider == null ? 'Service' : providerLabel(provider),
          zone == null ? null : serviceLocation(id, connection),
        ),
        if (zone != null)
          (
            ref
                    .watch(knownResourcesProvider(connection))
                    .value
                    ?.where((r) => r.id.value == zone)
                    .firstOrNull
                    ?.safeName ??
                'Domain',
            null,
          ),
      ];
    }
    return [(workspace.name, null), (section.label, null)];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crumbs = _crumbs(ref);
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (index, (label, location)) in crumbs.indexed) ...[
          if (index > 0)
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text('/', style: muted),
              ),
            ),
          if (location == null)
            Text(
              label,
              style: index == crumbs.length - 1
                  ? context.text.titleSmall
                  : muted,
            )
          else
            Semantics(
              link: true,
              child: TapSurface(
                onTap: () => context.go(location),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(label, style: muted),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class NotificationsButton extends StatelessWidget {
  const NotificationsButton(this.workspace, {super.key});

  final WorkspaceId workspace;

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: LucideIcons.bell,
    label: 'Notifications',
    onPressed: () => showNotifications(context, workspace),
  );
}

/// Always visible in the demo, with a way out when there is a live app.
class DemoIndicator extends ConsumerWidget {
  const DemoIndicator({this.canExit = true, super.key});

  /// False where only the label fits.
  final bool canExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(appEnvironmentProvider).isDemo) {
      return const SizedBox.shrink();
    }
    final exit = ref.watch(demoControlsProvider).exit;
    if (canExit && exit != null) {
      return OutlinedButton(onPressed: exit, child: const Text('Exit demo'));
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.colors.elevated,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Text('Demo', style: context.text.labelMedium),
    );
  }
}
