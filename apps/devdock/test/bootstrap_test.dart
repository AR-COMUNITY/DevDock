import 'dart:convert';
import 'dart:io';

import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/bootstrap.dart';
import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/features/errors/presentation/error_screens.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('live starts at setup because nothing is saved', (tester) async {
    await tester.pumpWidget(
      const BootstrapGate(createEnvironment: AppEnvironment.live),
    );
    await tester.pumpAndSettle();

    expect(find.text('Set up DevDock'), findsOneWidget);
    expect(currentPath(tester), '/start');
    expect(find.text('Demo'), findsNothing);
  });

  testWidgets('demo entry point opens Home, labeled, with no exit', (
    tester,
  ) async {
    await tester.pumpWidget(
      const BootstrapGate(createEnvironment: createDemoEnvironment),
    );
    await tester.pumpAndSettle();

    expect(currentPath(tester), '/w/demo-ws-1/home');
    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Exit demo'), findsNothing);
  });

  testWidgets('Try demo and Exit demo use separate scopes', (tester) async {
    await pumpHost(tester, environment: const AppEnvironment.live());
    final live = containerOf(tester);
    expect(live.read(workspacesProvider), isEmpty);

    await tester.tap(find.text('Try demo'));
    await tester.pumpAndSettle();
    final demo = containerOf(tester);
    expect(demo, isNot(same(live)));
    expect(demo.read(clockProvider).now(), DateTime.utc(2026, 12, 30, 3, 25));
    expect(currentPath(tester), '/w/demo-ws-1/home');

    await tester.tap(find.text('Exit demo'));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(workspacesProvider), isEmpty);
    expect(currentPath(tester), '/start');
  });

  testWidgets('a failed start hides details and can be retried', (
    tester,
  ) async {
    var attempts = 0;
    AppEnvironment create() {
      attempts++;
      if (attempts == 1) throw StateError('FAKE_SENTINEL');
      return createDemoEnvironment();
    }

    await tester.pumpWidget(BootstrapGate(createEnvironment: create));
    await tester.pumpAndSettle();
    expect(find.text('DevDock could not start'), findsOneWidget);
    expect(find.textContaining('FAKE_SENTINEL'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(shell, findsOneWidget);
  });

  testWidgets('a widget that fails to build is replaced without details', (
    tester,
  ) async {
    final onError = FlutterError.onError;
    final builder = ErrorWidget.builder;
    final platformOnError = tester.platformDispatcher.onError;
    installErrorHandlers();
    FlutterError.onError = onError;
    await tester.pumpWidget(
      Builder(builder: (_) => throw StateError('FAKE_SENTINEL')),
    );
    ErrorWidget.builder = builder;
    tester.platformDispatcher.onError = platformOnError;

    expect(tester.takeException(), isStateError);
    expect(find.byType(PanelError), findsOneWidget);
    expect(find.textContaining('FAKE_SENTINEL'), findsNothing);
  });

  test('demo workspaces and clock match fixtures/demo.json', () {
    final fixture = jsonDecode(
      File('../../fixtures/demo.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final others = fixture['otherWorkspaces'] as Map<String, dynamic>;
    final demo = createDemoEnvironment();

    expect(demo.workspaces.map((w) => w.name), [
      fixture['workspace'],
      ...others.keys,
    ]);
    expect(
      demo.clock.now(),
      DateTime.parse(fixture['clock'] as String).toUtc(),
    );
  });
}
