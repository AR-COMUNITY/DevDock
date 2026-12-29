import 'package:devdock/app/app_environment.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'helpers.dart';

void main() {
  const invalid = {
    'unknown page': '/nope',
    'unknown workspace': '/w/missing/home',
    'unknown workspace without a section': '/w/missing',
    'unknown section': '/w/demo-ws-1/nope',
    'unknown tool': '/w/demo-ws-1/tools/nope',
  };
  for (final MapEntry(key: name, value: location) in invalid.entries) {
    testWidgets('$name shows not found and leads home', (tester) async {
      await pumpHost(tester, location: location);

      expect(find.text('Page not found'), findsOneWidget);
      expect(shell, findsNothing);

      await tester.tap(find.text('Go to Home'));
      await tester.pumpAndSettle();
      expect(currentPath(tester), '/w/demo-ws-1/home');
    });
  }

  testWidgets('platform deep link opens the requested section', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue =
        '/w/demo-ws-2/activity';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpHost(tester);

    expect(currentPath(tester), '/w/demo-ws-2/activity');
  });

  testWidgets('invalid link received while running shows not found', (
    tester,
  ) async {
    await pumpHost(tester);
    await tester.binding.handlePushRoute('/w/missing/projects');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
  });

  testWidgets('workspace link without a section opens Home', (tester) async {
    await pumpHost(tester, location: '/w/demo-ws-3');
    expect(currentPath(tester), '/w/demo-ws-3/home');
  });

  testWidgets('setup is skipped once a workspace exists', (tester) async {
    await pumpHost(tester, location: '/start');
    expect(currentPath(tester), '/w/demo-ws-1/home');
  });

  for (final location in ['/', '/w/demo-ws-1/projects']) {
    testWidgets('empty install sends $location to setup', (tester) async {
      await pumpHost(
        tester,
        environment: const AppEnvironment.live(),
        location: location,
      );
      expect(currentPath(tester), '/start');
    });
  }

  testWidgets('back goes to Home first, then leaves the app', (tester) async {
    await pumpHost(tester, location: '/w/demo-ws-1/services');

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/w/demo-ws-1/home');

    // Unhandled: Android then closes the app.
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('back closes a pushed page before leaving the section', (
    tester,
  ) async {
    await pumpHost(tester, location: '/w/demo-ws-1/services');
    final nested = tester.element(
      find.text('This section is not available yet.'),
    );
    Navigator.of(nested)
        .push<void>(
          PageRouteBuilder(pageBuilder: (_, _, _) => const Text('Detail')),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsNothing);
    expect(GoRouterState.of(nested).uri.path, '/w/demo-ws-1/services');
  });

  testWidgets('back from not found goes Home', (tester) async {
    await pumpHost(tester, location: '/nope');
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/w/demo-ws-1/home');
  });
}
