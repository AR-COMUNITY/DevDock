import 'package:devdock/catalog/catalog_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> pumpCatalog(
  WidgetTester tester,
  double width, {
  double scale = 1,
  ThemeMode mode = ThemeMode.dark,
}) async {
  // Tall enough to lay out and check the whole catalog at once.
  setWindow(tester, Size(width, 16000));
  tester.platformDispatcher
    ..textScaleFactorTestValue = scale
    ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(CatalogApp(mode: mode));
  await tester.pumpAndSettle();
}

void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('catalog fits every width at text scale $scale', (
      tester,
    ) async {
      for (final width in [360.0, 390.0, 600.0, 768.0, 1440.0, 1728.0]) {
        await pumpCatalog(tester, width, scale: scale);
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
    });
  }

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('catalog meets accessibility guidelines in ${mode.name}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpCatalog(tester, 390, mode: mode);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }
}
