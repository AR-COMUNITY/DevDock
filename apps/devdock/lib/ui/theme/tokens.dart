import 'package:material_ui/material_ui.dart';

/// Semantic colors. Dark mirrors `fixtures/tokens.json`; a test keeps them in
/// sync. Light has its own values for the same roles.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.success,
    required this.warning,
    required this.error,
    required this.building,
  });

  static const dark = AppColors(
    background: Color(0xFF0A0A0C),
    surface: Color(0xFF141416),
    elevated: Color(0xFF1C1C1F),
    border: Color(0xFF2A2A2E),
    primary: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF0A0A0C),
    secondary: Color(0xFFA1A1AA),
    success: Color(0xFF22C55E),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFEF4444),
    building: Color(0xFF3B82F6),
  );

  static const light = AppColors(
    background: Color(0xFFFAFAFA),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFEDEDF0),
    border: Color(0xFFDCDCE0),
    primary: Color(0xFF0A0A0C),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF5B5B64),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    error: Color(0xFFC81E1E),
    building: Color(0xFF2563EB),
  );

  final Color background;
  final Color surface;
  final Color elevated;
  final Color border;

  /// Main text, and the fill of primary buttons.
  final Color primary;
  final Color onPrimary;

  /// Supporting text.
  final Color secondary;
  final Color success;
  final Color warning;
  final Color error;
  final Color building;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      elevated: mix(elevated, other.elevated),
      border: mix(border, other.border),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      secondary: mix(secondary, other.secondary),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
      building: mix(building, other.building),
    );
  }
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;

  static const values = [xs, sm, md, lg, xl, xxl, xxxl];
}

abstract final class AppRadius {
  static const control = 8.0;
  static const card = 12.0;
  static const sheet = 20.0;
}

abstract final class AppFonts {
  static const sans = 'Geist';
  static const mono = 'Geist Mono';
}

abstract final class AppTextSizes {
  static const caption = 12.0;
  static const body = 14.0;
  static const large = 16.0;
  static const section = 20.0;
  static const titleCompact = 24.0;
  static const titleWide = 28.0;

  static const mobile = [caption, body, large, section, titleCompact];
  static const desktop = [caption, body, large, section, titleWide];
}

extension AppThemeContext on BuildContext {
  /// Falls back to dark where no app theme exists, such as error widgets.
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.dark;

  TextTheme get text => Theme.of(this).textTheme;
}
