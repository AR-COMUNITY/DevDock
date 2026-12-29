// Renders screens to build/visual for review next to references/.
//   flutter test --update-goldens test_visual
// Output is not a golden baseline and is not compared in CI.
import 'dart:io';

import 'package:devdock/app/app.dart';
import 'package:devdock/app/app_environment.dart';
import 'package:devdock/catalog/catalog_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_config/package_config.dart';

import '../test/helpers.dart';

Future<void> _loadFonts() async {
  final config = (await findPackageConfig(Directory.current, recurse: true))!;
  String asset(String package, String path) =>
      config[package]!.root.resolve(path).toFilePath();
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }

  const weights = ['Regular', 'Medium', 'SemiBold', 'Bold'];
  await load('Geist', [for (final w in weights) 'assets/fonts/Geist-$w.ttf']);
  await load('Geist Mono', [
    for (final w in weights) 'assets/fonts/GeistMono-$w.ttf',
  ]);
  await load('packages/lucide_icons_flutter/Lucide', [
    asset('lucide_icons_flutter', 'assets/lucide.ttf'),
  ]);
  final cache = Platform.environment['FLUTTER_ROOT'];
  await load('MaterialIcons', [
    '$cache/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

void main() {
  testWidgets('render', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    // Desktop sizes use desktop control heights.
    void usePlatform(Size size) => debugDefaultTargetPlatformOverride =
        size.width >= 1000 ? TargetPlatform.linux : null;

    Future<void> save(Type type, String name) => expectLater(
      find.byType(type),
      matchesGoldenFile('../build/visual/$name.png'),
    );

    for (final (name, size, location, live) in [
      ('mobile-390', const Size(390, 844), '/w/demo-ws-1/projects', false),
      ('rail-768', const Size(768, 1024), '/w/demo-ws-1/projects', false),
      ('desktop-1440', const Size(1440, 900), '/w/demo-ws-1/projects', false),
      ('home-390', const Size(390, 844), '/w/demo-ws-1/home', false),
      ('start-390', const Size(390, 844), '/start', true),
    ]) {
      setWindow(tester, size);
      usePlatform(size);
      await tester.pumpWidget(const SizedBox());
      await pumpHost(
        tester,
        location: location,
        environment: live ? const AppEnvironment.live() : null,
      );
      await save(DevDockHost, name);
      if (name == 'desktop-1440') {
        // Lands on the workspace picker: shows the focus ring.
        for (var i = 0; i < 3; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        }
        await tester.pumpAndSettle();
        await save(DevDockHost, 'desktop-1440-focus');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
        await tester.pumpAndSettle();
        await save(DevDockHost, 'desktop-1440-search');
      }
      if (name == 'mobile-390') {
        await tester.tap(find.text('AR Projects'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'mobile-390-picker');
      }
    }

    for (final (name, size, mode, scale) in [
      ('catalog-390-dark', const Size(390, 9000), ThemeMode.dark, 1.0),
      ('catalog-1440-dark', const Size(1440, 5200), ThemeMode.dark, 1.0),
      ('catalog-1440-light', const Size(1440, 5200), ThemeMode.light, 1.0),
      ('catalog-360-dark-200', const Size(360, 15000), ThemeMode.dark, 2.0),
    ]) {
      setWindow(tester, size);
      usePlatform(size);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(CatalogApp(mode: mode));
      await tester.pumpAndSettle();
      await save(CatalogApp, name);
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    debugDefaultTargetPlatformOverride = null;
  });
}
