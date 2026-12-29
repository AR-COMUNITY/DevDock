import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

enum IconButtonStyle { plain, outlined, filled }

/// Icon-only button. [label] is both the tooltip and the spoken name.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.style = IconButtonStyle.plain,
    this.color,
    this.isToggled,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final IconButtonStyle style;
  final Color? color;

  /// Null for buttons that are not toggles.
  final bool? isToggled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final focus = WidgetStateProperty.resolveWith<BorderSide?>((states) {
      if (states.contains(WidgetState.focused)) {
        return style == IconButtonStyle.filled
            ? BorderSide(
                color: colors.building,
                width: 3,
                strokeAlign: BorderSide.strokeAlignOutside,
              )
            : BorderSide(color: colors.primary, width: 2);
      }
      return style == IconButtonStyle.outlined
          ? BorderSide(color: colors.border)
          : null;
    });
    return Semantics(
      toggled: isToggled,
      child: IconButton(
        onPressed: onPressed,
        tooltip: label,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          foregroundColor: style == IconButtonStyle.filled
              ? colors.onPrimary
              : color ?? colors.primary,
          backgroundColor: style == IconButtonStyle.filled
              ? colors.primary
              : null,
        ).copyWith(side: focus),
      ),
    );
  }
}
