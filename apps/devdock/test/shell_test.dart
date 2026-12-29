import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/bottom_navigation.dart';
import 'package:devdock/app/shell/nav_surface.dart';
import 'package:devdock/app/shell/side_navigation.dart';
import 'package:devdock/app/shell/window_class.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('window classes change at 600 and 960', () {
    expect(WindowClass.of(599.9), WindowClass.compact);
    expect(WindowClass.of(600), WindowClass.medium);
    expect(WindowClass.of(959.9), WindowClass.medium);
    expect(WindowClass.of(960), WindowClass.expanded);
  });

  testWidgets('resize swaps navigation and keeps page state', (tester) async {
    setWindow(tester, const Size(390, 844));
    await pumpHost(tester, location: '/w/demo-ws-1/projects');
    final navigator = tester.state(find.byType(Navigator).last);
    expect(find.byType(BottomNavigation), findsOneWidget);
    expect(find.byType(SideNavigation), findsNothing);

    tester.view.physicalSize = const Size(768, 1024);
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigation), findsNothing);
    expect(tester.getSize(find.byType(SideNavigation)).width, 72);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(SideNavigation)).width, 240);
    expect(find.text('Terminal'), findsOneWidget);

    expect(currentPath(tester), '/w/demo-ws-1/projects');
    expect(tester.state(find.byType(Navigator).last), same(navigator));
  });

  testWidgets('bottom bar reaches all five destinations', (tester) async {
    setWindow(tester, const Size(390, 844));
    await pumpHost(tester);
    for (final label in [
      'Projects',
      'Services',
      'Activity',
      'Settings',
      'Home',
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigation),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(currentPath(tester), '/w/demo-ws-1/${label.toLowerCase()}');
    }
  });

  testWidgets('no bottom destination is selected while a tool is open', (
    tester,
  ) async {
    setWindow(tester, const Size(390, 844));
    await pumpHost(tester, location: '/w/demo-ws-1/tools/terminal');
    final semantics = tester.ensureSemantics();
    for (final label in ['Home', 'Projects', 'Services']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isSelected: false),
      );
    }
    semantics.dispose();
  });

  testWidgets('rail items expose label and selection', (tester) async {
    final semantics = tester.ensureSemantics();
    setWindow(tester, const Size(768, 1024));
    await pumpHost(tester, location: '/w/demo-ws-1/services');
    expect(
      tester.getSemantics(find.bySemanticsLabel('Services').first),
      isSemantics(label: 'Services', isButton: true, isSelected: true),
    );
    semantics.dispose();
  });

  testWidgets('sidebar works from the keyboard', (tester) async {
    setWindow(tester, const Size(1440, 900));
    await pumpHost(tester);
    String? focusedLabel() => FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<NavSurface>()
        ?.label;

    final visited = <String>[];
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      if (focusedLabel() case final label?) visited.add(label);
    }
    expect(visited.toSet(), {for (final s in AppSection.values) s.label});

    while (focusedLabel() != 'Projects') {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/w/demo-ws-1/projects');
  });

  const sizes = [
    Size(360, 800),
    Size(390, 844),
    Size(412, 915),
    Size(600, 400),
    Size(768, 1024),
    Size(1024, 768),
    Size(1440, 900),
    Size(1728, 1080),
  ];
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('nothing overflows at text scale $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in sizes) {
        setWindow(tester, size);
        for (final (environment, location) in [
          (null, '/w/demo-ws-1/services'),
          (null, '/nope'),
          (const AppEnvironment.live(), '/start'),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await pumpHost(tester, environment: environment, location: location);
          expect(tester.takeException(), isNull, reason: '$size $location');
        }
      }
    });
  }
}
