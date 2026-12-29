import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/app/shell/nav_surface.dart';
import 'package:devdock/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Sidebar for wide windows, or a 72 dp icon rail when [compact].
class SideNavigation extends StatelessWidget {
  const SideNavigation({
    required this.compact,
    required this.workspaceName,
    required this.current,
    required this.onSelect,
    super.key,
  });

  final bool compact;
  final String workspaceName;
  final AppSection current;
  final ValueChanged<AppSection> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget item(AppSection section) => _SideNavigationItem(
      section: section,
      compact: compact,
      selected: section == current,
      onTap: () => onSelect(section),
    );

    return Container(
      width: compact ? 72 : 240,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: ShellColors.border)),
      ),
      child: SafeArea(
        right: false,
        child: FocusTraversalGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(compact ? 20 : 24, 16, 8, 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(showName: !compact),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    if (!compact) _WorkspaceLabel(name: workspaceName),
                    for (final section in AppSection.primary)
                      if (section != AppSection.settings) item(section),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    if (!compact)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Text(
                          'Tools',
                          style: TextStyle(
                            color: ShellColors.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    for (final section in AppSection.tools) item(section),
                  ],
                ),
              ),
              const Divider(indent: 12, endIndent: 12),
              Padding(
                padding: const EdgeInsets.all(12),
                child: item(AppSection.settings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceLabel extends StatelessWidget {
  const _WorkspaceLabel({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: ShellColors.border),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Projects',
          style: TextStyle(fontSize: 12, color: ShellColors.secondary),
        ),
        Text(name, style: const TextStyle(fontSize: 14)),
      ],
    ),
  );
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
    final icon = Icon(section.icon, size: 20, color: ShellColors.primary);
    final item = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: NavSurface(
        label: section.label,
        selected: selected,
        color: selected ? ShellColors.elevated : Colors.transparent,
        onTap: onTap,
        child: compact
            ? Center(child: icon)
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    icon,
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        section.label,
                        style: const TextStyle(fontSize: 14),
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
