import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/app/shell/nav_surface.dart';
import 'package:devdock/app/shell/workspace_picker.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Sidebar for wide windows, or a 72 dp icon rail when [compact].
class SideNavigation extends StatelessWidget {
  const SideNavigation({
    required this.compact,
    required this.workspaceName,
    required this.onSwitchWorkspace,
    required this.current,
    required this.onSelect,
    this.onToggle,
    super.key,
  });

  final bool compact;
  final String workspaceName;
  final VoidCallback onSwitchWorkspace;
  final AppSection current;
  final ValueChanged<AppSection> onSelect;

  /// Folds or unfolds the sidebar. Null where only the rail fits.
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    Widget item(AppSection section) => _SideNavigationItem(
      section: section,
      compact: compact,
      selected: section == current,
      onTap: () => onSelect(section),
    );
    final toggle = onToggle == null
        ? null
        : AppIconButton(
            icon: compact
                ? LucideIcons.panelLeftOpen
                : LucideIcons.panelLeftClose,
            label: compact ? 'Expand sidebar' : 'Collapse sidebar',
            color: context.colors.secondary,
            onPressed: onToggle,
          );

    // The 1 dp border takes part of the right side; keep targets 48 dp wide.
    const right = AppSpacing.md - 1;

    return Container(
      width: compact ? 72 : 240,
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        right: false,
        child: FocusTraversalGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 60),
                padding: EdgeInsets.only(
                  left: compact ? 20 : AppSpacing.xl,
                  right: compact ? 0 : AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: BrandMark(showName: !compact),
                      ),
                    ),
                    if (!compact) ?toggle,
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    right,
                    AppSpacing.md,
                  ),
                  children: [
                    WorkspaceTile(
                      name: workspaceName,
                      compact: compact,
                      onTap: onSwitchWorkspace,
                    ),
                    SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
                    for (final section in AppSection.primary)
                      if (section != AppSection.settings) item(section),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Divider(),
                    ),
                    if (!compact)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Text(
                          'Tools',
                          style: context.text.labelLarge?.copyWith(
                            color: context.colors.secondary,
                          ),
                        ),
                      ),
                    for (final section in AppSection.tools) item(section),
                  ],
                ),
              ),
              const Divider(indent: AppSpacing.md, endIndent: right),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  right,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    item(AppSection.settings),
                    if (compact && toggle != null) Center(child: toggle),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavigationItem extends StatelessWidget {
  const _SideNavigationItem({
    required this.section,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final AppSection section;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(section.icon, size: 20);
    final item = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: NavSurface(
        label: section.label,
        selected: selected,
        color: selected ? context.colors.border : Colors.transparent,
        onTap: onTap,
        child: compact
            ? Center(child: icon)
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    icon,
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Text(
                        section.label,
                        style: context.text.labelLarge,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
    return compact
        ? Tooltip(
            message: section.label,
            excludeFromSemantics: true,
            child: item,
          )
        : item;
  }
}
