import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Neutral square or round avatar with up to two letters.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(
    this.name, {
    this.size = 32,
    this.round = false,
    super.key,
  });

  final String name;
  final double size;
  final bool round;

  static String initialsOf(String name) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    if (first.isEmpty) return '?';
    // "AR Projects" is AR, "Personal" is P.
    if (first.length <= 2) return first.toUpperCase();
    return first.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colors.border,
        borderRadius: BorderRadius.circular(
          round ? size / 2 : AppRadius.control,
        ),
      ),
      child: Text(
        initialsOf(name),
        textScaler: TextScaler.noScaling,
        style: context.text.titleSmall?.copyWith(fontSize: size * .38),
      ),
    ),
  );
}

/// Colored project tile with letters or an icon.
class ProjectAvatar extends StatelessWidget {
  const ProjectAvatar({
    required this.color,
    this.letters,
    this.icon,
    this.size = 48,
    super.key,
  }) : assert((letters == null) != (icon == null), 'Give letters or an icon');

  final Color color;
  final String? letters;
  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final foreground = color.computeLuminance() > .3
        ? const Color(0xFF0A0A0C)
        : Colors.white;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          // Keeps a white tile visible on the light theme.
          border: color == context.colors.surface
              ? Border.all(color: context.colors.border)
              : null,
          borderRadius: BorderRadius.circular(size * .22),
        ),
        child: icon != null
            ? Icon(icon, size: size * .55, color: foreground)
            : Text(
                letters!,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: foreground,
                  fontSize: size * (letters!.length > 1 ? .42 : .54),
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
      ),
    );
  }
}
