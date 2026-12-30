// Renders the GitHub screens to build/visual, with GitHub answered from memory.
//   flutter test --update-goldens test_visual/github_render_test.dart
import 'package:devdock/app/app.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/fonts.dart';
import '../test/github_world.dart';
import '../test/helpers.dart';

void main() {
  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(1440, 900), 1.0),
    (const Size(360, 1600), 2.0),
  ]) {
    final suffix = '${size.width.toInt()}${scale == 1 ? '' : '-200'}';
    testWidgets('render $suffix', (tester) async {
      await tester.runAsync(loadAppFonts);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      setWindow(tester, size);
      if (size.width >= 1000) {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      }
      Future<void> save(String name) => expectLater(
        find.byType(DevDockHost),
        matchesGoldenFile('../build/visual/github-$name-$suffix.png'),
      );

      final world = GitHubWorld();
      await world.start();
      await pumpHost(
        tester,
        environment: await world.reopen(),
        location: world.at('services'),
      );
      await tap(tester, 'Connect service');
      await tap(tester, 'GitHub');
      await save('token');
      await tester.enterText(field('Token'), otherToken);
      await tap(tester, 'Continue');
      await save('account');
      await tap(tester, 'Cancel');

      await tester.pumpWidget(const SizedBox());
      await world.connect(sentinel, projects: {101: 'Shop', 102: 'Notes'});
      await world.connect(otherToken, projects: {103: 'Team API'});
      await pumpHost(
        tester,
        environment: await world.reopen(),
        location: world.at('projects'),
      );
      await save('projects');
      await tap(tester, size.width < 600 ? 'Import project' : 'Import');
      await tap(tester, 'GitHub • aoyami');
      await save('import');
      await tap(tester, 'aoyami/shop');
      await tap(tester, 'Preview (1)');
      await save('preview');
      await tap(tester, 'Back');
      await tap(tester, 'Cancel');

      Future<void> open(String path, String name) async {
        goTo(tester, world.at(path));
        await tester.pumpAndSettle();
        await save(name);
      }

      final projects = (await world.data()).projects;
      ProjectData named(String name) =>
          projects.singleWhere((p) => p.project.name == name);
      String at(ProjectData project) =>
          'projects/${project.project.id.value}'
          '/e/${project.project.defaultEnvironmentId!.value}';
      await open('${at(named('Shop'))}/overview', 'project');
      await open('${at(named('Shop'))}/deployments', 'runs');
      await open('${at(named('Team API'))}/deployments/601', 'failed');
      await open('activity', 'activity');
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
