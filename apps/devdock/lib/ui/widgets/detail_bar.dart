import 'package:devdock/app/shell/shell_header.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Top bar of a page below a section on compact windows.
class DetailBar extends StatelessWidget {
  const DetailBar({required this.parent, this.title, this.menu, super.key});

  /// Where Back leads when the page was opened directly.
  final String parent;
  final String? title;
  final Widget? menu;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.sm,
    ),
    child: Row(
      children: [
        AppIconButton(
          icon: LucideIcons.arrowLeft,
          label: 'Back',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(parent),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: title == null
              ? const SizedBox.shrink()
              : Semantics(
                  header: true,
                  child: Text(title!, style: context.text.titleLarge),
                ),
        ),
        const DemoIndicator(canExit: false),
        if (menu == null) const SizedBox(width: AppSpacing.md) else menu!,
      ],
    ),
  );
}
