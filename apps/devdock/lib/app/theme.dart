import 'package:material_ui/material_ui.dart';

/// Minimum colors for the empty shell, copied from `fixtures/tokens.json`.
/// Phase 02 replaces this with the full typed token set.
abstract final class ShellColors {
  static const background = Color(0xFF0A0A0C);
  static const surface = Color(0xFF141416);
  static const elevated = Color(0xFF1C1C1F);
  static const border = Color(0xFF2A2A2E);
  static const primary = Color(0xFFFFFFFF);
  static const secondary = Color(0xFFA1A1AA);
}

ThemeData buildDarkTheme() {
  const scheme = ColorScheme.dark(
    primary: ShellColors.primary,
    onPrimary: ShellColors.background,
    secondary: ShellColors.primary,
    onSecondary: ShellColors.background,
    surface: ShellColors.background,
    onSurface: ShellColors.primary,
    onSurfaceVariant: ShellColors.secondary,
    outline: ShellColors.border,
    outlineVariant: ShellColors.border,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  // Keyboard focus is a white ring: the border color alone has low contrast.
  final side = WidgetStateProperty.resolveWith<BorderSide?>(
    (states) => states.contains(WidgetState.focused)
        ? const BorderSide(color: ShellColors.primary, width: 2)
        : const BorderSide(color: ShellColors.border),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: ShellColors.background,
    splashFactory: NoSplash.splashFactory,
    dividerTheme: const DividerThemeData(
      color: ShellColors.border,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: ShellColors.primary,
        shape: shape,
      ).copyWith(side: side),
    ),
  );
}
