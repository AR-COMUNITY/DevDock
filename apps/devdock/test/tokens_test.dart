import 'dart:convert';
import 'dart:io';

import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  test('dark tokens match fixtures/tokens.json', () {
    final json = jsonDecode(
      File('../../fixtures/tokens.json').readAsStringSync(),
    ) as Map<String, Object?>;
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    const c = AppColors.dark;
    expect({
      'background': hex(c.background),
      'surface': hex(c.surface),
      'elevated': hex(c.elevated),
      'border': hex(c.border),
      'primary': hex(c.primary),
      'secondary': hex(c.secondary),
      'success': hex(c.success),
      'warning': hex(c.warning),
      'error': hex(c.error),
      'building': hex(c.building),
    }, json['colors']);
    expect(AppSpacing.values, json['spacing']);
    expect({
      'control': AppRadius.control,
      'card': AppRadius.card,
      'sheet': AppRadius.sheet,
    }, json['radius']);
    expect({
      'family': AppFonts.sans,
      'mono': AppFonts.mono,
      'mobile': AppTextSizes.mobile,
      'desktop': AppTextSizes.desktop,
    }, json['type']);
  });

  for (final (name, c) in [
    ('dark', AppColors.dark),
    ('light', AppColors.light),
  ]) {
    test('$name colors have enough contrast', () {
      for (final background in [c.background, c.surface, c.elevated]) {
        expect(contrast(c.primary, background), greaterThanOrEqualTo(7));
        expect(contrast(c.secondary, background), greaterThanOrEqualTo(4.5));
        // Error is also used as text; the others only as dots and lines.
        expect(contrast(c.error, background), greaterThanOrEqualTo(4.5));
        for (final mark in [c.success, c.warning, c.building]) {
          expect(contrast(mark, background), greaterThanOrEqualTo(3));
        }
      }
      expect(contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(7));
    });
  }

  test('themes carry their own palette and the bundled font', () {
    for (final (theme, colors, brightness) in [
      (buildDarkTheme(), AppColors.dark, Brightness.dark),
      (buildLightTheme(), AppColors.light, Brightness.light),
    ]) {
      expect(theme.extension<AppColors>(), same(colors));
      expect(theme.brightness, brightness);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Geist');
    }
  });

  test('bundled fonts and their license exist', () {
    final fonts = Directory('assets/fonts')
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .toSet();
    expect(fonts.where((f) => f.endsWith('.ttf')), hasLength(8));
    expect(fonts, contains('OFL.txt'));
  });
}
