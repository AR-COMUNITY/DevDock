import 'package:devdock/ui/theme/tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

ThemeData buildDarkTheme() => _build(AppColors.dark, Brightness.dark);
ThemeData buildLightTheme() => _build(AppColors.light, Brightness.light);

/// Touch platforms need 48 dp; pointer platforms can be denser.
double get controlHeight => switch (defaultTargetPlatform) {
  TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => 48,
  _ => 40,
};

ThemeData _build(AppColors colors, Brightness brightness) {
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );
  final text = _textTheme(colors);
  final focusRing = BorderSide(color: colors.primary, width: 2);
  final height = controlHeight;

  // The border color alone has low contrast, so focus is a full ring. Filled
  // buttons draw theirs outside, where it does not blend into the fill.
  final outlineSide = WidgetStateProperty.resolveWith<BorderSide?>(
    (states) => states.contains(WidgetState.focused)
        ? focusRing
        : BorderSide(color: colors.border),
  );
  final filledSide = WidgetStateProperty.resolveWith<BorderSide?>(
    (states) => states.contains(WidgetState.focused)
        ? BorderSide(
            color: colors.building,
            width: 3,
            strokeAlign: BorderSide.strokeAlignOutside,
          )
        : null,
  );
  final plainSide = WidgetStateProperty.resolveWith<BorderSide?>(
    (states) => states.contains(WidgetState.focused) ? focusRing : null,
  );
  final overlay = WidgetStateProperty.resolveWith<Color?>(
    (states) => states.contains(WidgetState.pressed)
        ? colors.primary.withValues(alpha: .12)
        : states.contains(WidgetState.hovered)
        ? colors.primary.withValues(alpha: .06)
        : Colors.transparent,
  );

  OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.primary,
      onSecondary: colors.onPrimary,
      error: colors.error,
      onError: colors.onPrimary,
      surface: colors.background,
      onSurface: colors.primary,
      onSurfaceVariant: colors.secondary,
      outline: colors.border,
      outlineVariant: colors.border,
      surfaceTint: Colors.transparent,
    ),
    extensions: [colors],
    fontFamily: AppFonts.sans,
    textTheme: text,
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: colors.background,
    splashFactory: NoSplash.splashFactory,
    hoverColor: colors.primary.withValues(alpha: .04),
    highlightColor: colors.primary.withValues(alpha: .06),
    focusColor: Colors.transparent,
    iconTheme: IconThemeData(color: colors.primary, size: 20),
    dividerTheme: DividerThemeData(
      color: colors.border,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: Size(height, height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        iconSize: 18,
        // Dark text on white looks thinner than white on dark.
        textStyle: text.titleSmall,
        shape: shape,
      ).copyWith(side: filledSide),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(height, height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        iconSize: 18,
        foregroundColor: colors.primary,
        textStyle: text.labelLarge,
        shape: shape,
      ).copyWith(side: outlineSide, overlayColor: overlay),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: Size(height, height),
        foregroundColor: colors.primary,
        textStyle: text.labelLarge,
        shape: shape,
      ).copyWith(side: plainSide, overlayColor: overlay),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        iconSize: 20,
        shape: shape,
      ).copyWith(overlayColor: overlay),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      filled: true,
      fillColor: colors.background,
      hoverColor: Colors.transparent,
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        // Line height is 20, so this adds up to the control height.
        vertical: (height - 20) / 2,
      ),
      hintStyle: text.bodyMedium?.copyWith(color: colors.secondary),
      helperStyle: text.bodySmall?.copyWith(color: colors.secondary),
      errorStyle: text.bodySmall?.copyWith(color: colors.error),
      errorMaxLines: 3,
      prefixIconColor: colors.secondary,
      suffixIconColor: colors.secondary,
      enabledBorder: inputBorder(colors.border),
      disabledBorder: inputBorder(colors.border),
      focusedBorder: inputBorder(colors.primary, 2),
      errorBorder: inputBorder(colors.error),
      focusedErrorBorder: inputBorder(colors.error, 2),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.primary,
      selectionColor: colors.building.withValues(alpha: .4),
      selectionHandleColor: colors.primary,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors.elevated),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.xs)),
        shape: WidgetStatePropertyAll(shape),
        side: WidgetStatePropertyAll(BorderSide(color: colors.border)),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style:
          MenuItemButton.styleFrom(
            minimumSize: Size(160, height),
            foregroundColor: colors.primary,
            iconColor: colors.primary,
            iconSize: 18,
            textStyle: text.bodyMedium,
            shape: shape,
          ).copyWith(
            side: plainSide,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.pressed)
                  ? colors.primary.withValues(alpha: .08)
                  : Colors.transparent,
            ),
          ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      elevation: 0,
      barrierColor: Colors.black.withValues(alpha: .6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.background,
      modalBackgroundColor: colors.background,
      modalBarrierColor: Colors.black.withValues(alpha: .6),
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: colors.secondary,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        side: BorderSide(color: colors.border),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.elevated,
      contentTextStyle: text.bodyMedium,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: BorderSide(color: colors.border),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      textStyle: text.bodySmall?.copyWith(color: colors.primary),
      decoration: BoxDecoration(
        color: colors.elevated,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.success
            : colors.elevated,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : colors.secondary,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? colors.primary
            : states.contains(WidgetState.selected)
            ? Colors.transparent
            : colors.secondary,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
  );
}

TextTheme _textTheme(AppColors colors) {
  TextStyle style(double size, FontWeight weight, double lineHeight) =>
      TextStyle(
        fontFamily: AppFonts.sans,
        color: colors.primary,
        fontSize: size,
        fontWeight: weight,
        height: lineHeight / size,
        letterSpacing: 0,
      );

  const regular = FontWeight.w400;
  const medium = FontWeight.w500;
  const semibold = FontWeight.w600;
  const bold = FontWeight.w700;

  return TextTheme(
    headlineMedium: style(AppTextSizes.titleWide, bold, 36),
    headlineSmall: style(AppTextSizes.titleCompact, bold, 32),
    titleLarge: style(AppTextSizes.section, semibold, 28),
    titleMedium: style(AppTextSizes.large, semibold, 22),
    titleSmall: style(AppTextSizes.body, semibold, 20),
    bodyLarge: style(AppTextSizes.large, regular, 24),
    bodyMedium: style(AppTextSizes.body, regular, 20),
    bodySmall: style(AppTextSizes.caption, regular, 16),
    labelLarge: style(AppTextSizes.body, medium, 20),
    labelMedium: style(AppTextSizes.caption, medium, 16),
    labelSmall: style(AppTextSizes.caption, medium, 16),
  );
}
