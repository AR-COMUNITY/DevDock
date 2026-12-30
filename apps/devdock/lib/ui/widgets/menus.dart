import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class AppMenuItem {
  const AppMenuItem({
    required this.label,
    required this.onSelected,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final IconData? icon;

  /// Null shows the item as unavailable.
  final VoidCallback? onSelected;
  final bool destructive;
}

void _toggle(MenuController controller) =>
    controller.isOpen ? controller.close() : controller.open();

/// Three-dot menu. Tapping it never triggers the card around it.
class AppOverflowMenu extends StatelessWidget {
  const AppOverflowMenu({
    required this.label,
    required this.items,
    this.vertical = false,
    super.key,
  });

  /// Names the target, for example "Actions for Youra".
  final String label;
  final List<AppMenuItem> items;

  /// Upright dots, for the top bar of a page.
  final bool vertical;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    consumeOutsideTap: true,
    menuChildren: [
      for (final item in items)
        MenuItemButton(
          onPressed: item.onSelected,
          leadingIcon: item.icon == null ? null : Icon(item.icon),
          style: item.destructive
              ? MenuItemButton.styleFrom(
                  foregroundColor: context.colors.error,
                  iconColor: context.colors.error,
                )
              : null,
          child: Text(item.label),
        ),
    ],
    builder: (context, controller, _) => AppIconButton(
      icon: vertical ? LucideIcons.ellipsisVertical : LucideIcons.ellipsis,
      label: label,
      onPressed: () => _toggle(controller),
    ),
  );
}

/// Dropdown for one choice out of a short list.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    super.key,
  });

  /// Spoken before the current value, for example "Sort".
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    consumeOutsideTap: true,
    menuChildren: [
      for (final MapEntry(:key, value: text) in options.entries)
        Semantics(
          selected: key == value,
          child: MenuItemButton(
            onPressed: onChanged == null ? null : () => onChanged!(key),
            trailingIcon: key == value ? const Icon(LucideIcons.check) : null,
            child: Text(text),
          ),
        ),
    ],
    builder: (context, controller, _) => OutlinedButton(
      onPressed: onChanged == null ? null : () => _toggle(controller),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(
              options[value] ?? '',
              semanticsLabel: '$label: ${options[value]}',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(LucideIcons.chevronDown, size: 18),
        ],
      ),
    ),
  );
}
