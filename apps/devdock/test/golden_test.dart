// Reviewed against references/. Update only after comparing again:
//   flutter test --update-goldens test/golden_test.dart
@TestOn('linux')
library;

import 'package:devdock/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fonts.dart';
import 'helpers.dart';

void main() {
  testWidgets('07C settings', (tester) async {
    await tester.runAsync(loadAppFonts);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    setWindow(tester, const Size(390, 844));
    await pumpHost(tester, location: '/w/demo-ws-1/settings');
    // The reference shows the lock turned on.
    await tester.tap(find.text('Biometric lock'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(DevDockHost),
      matchesGoldenFile('goldens/settings_390.png'),
    );
  });
}
