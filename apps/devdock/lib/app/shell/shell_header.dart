import 'package:devdock/app/providers.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/app/shell/quick_search.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class CompactHeader extends StatelessWidget {
  const CompactHeader({required this.section, super.key});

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
            const NotificationsButton()
          else
            const SizedBox(width: AppSpacing.sm),
        ],
      ),
    ),
  );
}

class WideHeader extends StatelessWidget {
  const WideHeader({
    required this.workspaceName,
    required this.section,
    required this.onSearch,
    required this.onSettings,
    super.key,
  });

  final String workspaceName;
  final AppSection section;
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
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: '$workspaceName   /   ',
                  style: TextStyle(color: context.colors.secondary),
                  children: [
                    TextSpan(
                      text: section.label,
                      style: context.text.titleSmall,
                    ),
                  ],
                ),
              ),
            ),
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
            const NotificationsButton(),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              tooltip: 'Open settings',
              padding: EdgeInsets.zero,
              onPressed: onSettings,
              icon: InitialsAvatar(workspaceName, round: true),
            ),
          ],
        ),
      );
    },
  );
}

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: LucideIcons.bell,
    label: 'Notifications',
    onPressed: () => showAppOverlay<void>(
      context,
      title: 'Notifications',
      builder: (_) =>
          const StateMessage(icon: LucideIcons.bell, title: 'No notifications'),
    ),
  );
}

/// Always visible in the demo, with a way out when there is a live app.
class DemoIndicator extends ConsumerWidget {
  const DemoIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(appEnvironmentProvider).isDemo) {
      return const SizedBox.shrink();
    }
    final exit = ref.watch(demoControlsProvider).exit;
    if (exit != null) {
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
