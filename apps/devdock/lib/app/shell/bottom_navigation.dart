import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/nav_surface.dart';
import 'package:devdock/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Five destinations with icons above labels.
///
/// Material's NavigationBar always marks one destination as selected, which
/// would be wrong while a tool is open.
class BottomNavigation extends StatelessWidget {
  const BottomNavigation({
    required this.current,
    required this.onSelect,
    super.key,
  });

  final AppSection current;
  final ValueChanged<AppSection> onSelect;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: ShellColors.background,
      border: Border(top: BorderSide(color: ShellColors.border)),
    ),
    child: SafeArea(
      top: false,
      // Labels share a fifth of the width each, so cap them like Material does.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Row(
          children: [
            for (final section in AppSection.primary)
              Expanded(child: _item(section)),
          ],
        ),
      ),
    ),
  );

  Widget _item(AppSection section) {
    final selected = section == current;
    final color = selected ? ShellColors.primary : ShellColors.secondary;
    return NavSurface(
      label: section.label,
      selected: selected,
      onTap: () => onSelect(section),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(section.compactIcon, size: 24, color: color),
            const SizedBox(height: 4),
            Text(
              section.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
