// Renders screens to build/visual for review next to references/.
//   flutter test --update-goldens test_visual
// Output is not a golden baseline and is not compared in CI.
import 'package:devdock/app/app.dart';
import 'package:devdock/catalog/catalog_app.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/fonts.dart';
import '../test/helpers.dart';

void main() {
  testWidgets('render', (tester) async {
    await tester.runAsync(loadAppFonts);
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
      ('settings-390', const Size(390, 844), '/w/demo-ws-1/settings', false),
      ('settings-768', const Size(768, 1024), '/w/demo-ws-1/settings', false),
      ('settings-1440', const Size(1440, 900), '/w/demo-ws-1/settings', false),
      ('start-390', const Size(390, 844), '/start', true),
    ]) {
      setWindow(tester, size);
      usePlatform(size);
      await tester.pumpWidget(const SizedBox());
      await pumpHost(
        tester,
        location: location,
        environment: live ? await emptyLive() : null,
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
      if (name == 'settings-390') {
        await tester.tap(find.text('Export backup'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'settings-390-exported');
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Import backup'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'settings-390-restore');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'settings-390-appearance');
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'settings-390-light');
      }
      if (name == 'start-390') {
        await tester.tap(find.text('Create workspace'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'create-390');
      }
      if (name == 'mobile-390') {
        await tester.tap(find.text('AR Projects'));
        await tester.pumpAndSettle();
        await save(DevDockHost, 'mobile-390-picker');
      }
    }

    for (final vault in [false, true]) {
      setWindow(tester, const Size(390, 844));
      final device = FakeDevice()..auth.result = AuthResult.canceled;
      if (vault) {
        final workspace = await device.workspaces.create('Work');
        await device.connections.connect(
          workspace.id,
          const NewConnection(
            provider: 'github',
            externalAccountId: '1',
            label: 'x',
          ),
          sentinel,
        );
        device.vault.isAvailable = false;
      } else {
        await device.settings.save(const DeviceSettings(appLock: true));
      }
      await tester.pumpWidget(const SizedBox());
      await pumpHost(tester, environment: await device.start());
      await save(DevDockHost, vault ? 'unlock-vault-390' : 'unlock-390');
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
