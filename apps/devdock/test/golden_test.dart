// One test per panel of references/, reviewed next to it. The review is in
// reports/PHASE-05-VISUAL.md. Update only after comparing again:
//   flutter test --update-goldens test/golden_test.dart
@TestOn('linux')
library;

import 'package:devdock/app/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'fonts.dart';
import 'helpers.dart';

const _mobile = Size(390, 844);
const _desktop = Size(1440, 900);
const _projects = '/w/demo-ws-1/projects';
const _aoyami = '$_projects/demo-p-aoyami/e/demo-p-aoyami-production';
const _youra = '$_projects/demo-p-youra/e/demo-p-youra-production';

void main() {
  void golden(
    String id,
    Size size,
    String location, [
    Future<void> Function(WidgetTester tester)? open,
  ]) => testWidgets(id, (tester) async {
    await tester.runAsync(loadAppFonts);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    setWindow(tester, size);
    // Desktop windows use desktop control heights.
    debugDefaultTargetPlatformOverride = size == _desktop
        ? TargetPlatform.linux
        : null;
    await pumpHost(tester, location: location);
    if (open != null) {
      await open(tester);
      await tester.pumpAndSettle();
    }
    await expectLater(
      find.byType(DevDockHost),
      matchesGoldenFile('goldens/$id.png'),
    );
    debugDefaultTargetPlatformOverride = null;
  });

  golden('01A_projects', _mobile, _projects);
  golden(
    '01B_workspaces',
    _mobile,
    _projects,
    (tester) => tester.tap(find.text('AR Projects')),
  );
  golden(
    '01C_project_list',
    _mobile,
    _projects,
    (tester) => tester.tap(find.byIcon(LucideIcons.list)),
  );
  golden('02_projects', _desktop, _projects);
  golden('03A_youra', _mobile, '$_youra/overview');
  golden(
    '03B_environments',
    _mobile,
    '$_youra/overview',
    (tester) => tester.tap(find.text('Production')),
  );
  golden(
    '03C_build_logs',
    _mobile,
    '$_youra/overview',
    (tester) => tester.tap(find.text('View logs')),
  );
  golden('04_youra_deployments', _desktop, '$_youra/deployments');
  golden('05A_home', _mobile, '/w/demo-ws-1/home');
  golden('05B_aoyami', _mobile, '$_aoyami/overview');
  golden(
    '05C_deployment',
    _mobile,
    '$_aoyami/deployments',
    (tester) => tester.tap(find.text('Ready').first),
  );
  golden('06_aoyami', _desktop, '$_aoyami/overview');
  golden('07A_services', _mobile, '/w/demo-ws-1/services');
  golden('07B_activity', _mobile, '/w/demo-ws-1/activity');
  golden(
    '07C_settings',
    _mobile,
    '/w/demo-ws-1/settings',
    // The reference shows the lock turned on.
    (tester) => tester.tap(find.text('Biometric lock')),
  );
  golden(
    '08_dns',
    _desktop,
    '/w/demo-ws-1/services/demo-c-cloudflare/dns/demo-r-zone-aoyami',
    (tester) => tester.tap(find.text('api')),
  );
}
