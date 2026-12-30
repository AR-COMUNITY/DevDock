import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fonts.dart';
import 'helpers.dart';

const _w = '/w/demo-ws-1';
const _aoyami = '$_w/projects/demo-p-aoyami/e/demo-p-aoyami-production';
const _youra = '$_w/projects/demo-p-youra/e/demo-p-youra-production';
const _zone = '$_w/services/demo-c-cloudflare/dns/demo-r-zone-aoyami';

const _screens = [
  '$_w/home',
  '$_w/projects',
  '$_w/services',
  '$_w/services/demo-c-cloudflare',
  '$_w/activity',
  '$_w/settings',
  '$_aoyami/overview',
  '$_aoyami/resources',
  '$_youra/overview',
  '$_youra/deployments',
  '$_youra/logs',
  '$_youra/settings',
  _zone,
  '$_zone/records/rec-3',
];

const _overlays = [
  ('$_w/projects', 'New project'),
  ('$_w/projects', 'Import'),
  ('$_w/services', 'Connect service'),
  ('$_youra/settings', 'Manage environments'),
  ('$_aoyami/resources', 'Add resource'),
];

/// A layout that does not fit throws while it is pumped.
void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    for (final size in const [
      Size(360, 800),
      Size(390, 844),
      Size(412, 915),
      Size(600, 400),
      Size(768, 1024),
      Size(1024, 768),
      Size(1440, 900),
      Size(1728, 1080),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()} at $scale', (
        tester,
      ) async {
        await tester.runAsync(loadAppFonts);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        setWindow(tester, size);
        await pumpHost(tester, location: _screens.first);

        Future<void> check(String place) async {
          await tester.pumpAndSettle();
          final error = tester.takeException();
          if (error != null) fail('$place: $error');
        }

        for (final screen in _screens) {
          goTo(tester, screen);
          await check(screen);
          expect(currentPath(tester), screen);
          final scrollable = find.byType(CustomScrollView);
          if (scrollable.evaluate().isNotEmpty) {
            await tester.drag(scrollable.last, const Offset(0, -4000));
            await check('$screen, scrolled');
          }
        }
        for (final (screen, action) in _overlays) {
          goTo(tester, screen);
          await tester.pumpAndSettle();
          final button = find.text(action);
          // Behind an icon or a menu on small screens.
          if (button.evaluate().isEmpty) continue;
          await tester.ensureVisible(button.last);
          await tester.pumpAndSettle();
          await tester.tap(button.last);
          await check('$screen, $action');
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      });
    }
  }
}
