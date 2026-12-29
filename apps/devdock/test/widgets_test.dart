import 'package:devdock/catalog/catalog_data.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/card_grid.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock/ui/widgets/sparkline.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> pumpWidgetInApp(WidgetTester tester, Widget child) =>
    tester.pumpWidget(
      MaterialApp(
        theme: buildDarkTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );

void main() {
  test('grid columns follow the available width', () {
    // Viewport minus the 240 dp sidebar and 32 dp page padding.
    expect(gridColumns(1440 - 304), 3);
    expect(gridColumns(1728 - 304), 4);
    expect(gridColumns(360 - 32), 1);
    expect(gridColumns(4000), 4);
  });

  testWidgets('pin and menu do not open the project', (tester) async {
    setWindow(tester, const Size(390, 844));
    var opened = 0;
    var pinned = 0;
    var renamed = 0;
    await pumpWidgetInApp(
      tester,
      ProjectCard(
        project: catalogProjects()[3],
        onOpen: () => opened++,
        onPin: () => pinned++,
        menu: [AppMenuItem(label: 'Rename', onSelected: () => renamed++)],
      ),
    );
    await tester.tap(find.byTooltip('Pin Youra'));
    await tester.tap(find.byTooltip('Actions for Youra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect((opened, pinned, renamed), (0, 1, 1));

    await tester.tap(find.text('Failed'));
    expect(opened, 1);
  });

  testWidgets('sheet closes with system back, dialog with Escape', (
    tester,
  ) async {
    Widget opener() => Builder(
      builder: (context) => OutlinedButton(
        onPressed: () => showAppOverlay<void>(
          context,
          title: 'Rename project',
          builder: (_) => const AppTextField(label: 'Name'),
        ),
        child: const Text('Open'),
      ),
    );
    setWindow(tester, const Size(390, 844));
    await pumpWidgetInApp(tester, opener());
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rename project'), findsNothing);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final opened = FocusManager.instance.primaryFocus;
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(FocusManager.instance.primaryFocus, same(opened));
  });

  testWidgets('sheet stays above the keyboard', (tester) async {
    setWindow(tester, const Size(390, 700));
    await pumpWidgetInApp(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAppOverlay<void>(
            context,
            title: 'Rename',
            builder: (_) => const AppTextField(label: 'Name'),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(TextField)).bottom,
      lessThanOrEqualTo(400),
    );
  });

  testWidgets('confirm focuses Cancel and only confirms on its button', (
    tester,
  ) async {
    setWindow(tester, const Size(1440, 900));
    final results = <bool>[];
    await pumpWidgetInApp(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(
            await showConfirm(
              context,
              title: 'Remove?',
              message: 'Nothing is deleted from the provider.',
              confirmLabel: 'Remove',
              destructive: true,
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await open();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await open();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(results, [false, false, true]);
  });

  group('AsyncPanel', () {
    Future<void> pumpPanel(
      WidgetTester tester,
      AsyncValue<List<String>> value, {
      VoidCallback? onRetry,
      bool offline = false,
      String? permission,
    }) => pumpWidgetInApp(
      tester,
      AsyncPanel<List<String>>(
        value: value,
        name: 'deployments',
        skeleton: const Text('skeleton'),
        isEmpty: (items) => items.isEmpty,
        isOffline: offline,
        lastSynced: '3 min ago',
        missingPermission: permission,
        onRetry: onRetry ?? () {},
        builder: (items) => Text(items.join()),
      ),
    );

    testWidgets('loading, data and empty', (tester) async {
      await pumpPanel(tester, const AsyncLoading());
      expect(find.text('skeleton'), findsOneWidget);
      await pumpPanel(tester, const AsyncData(['build']));
      expect(find.text('build'), findsOneWidget);
      await pumpPanel(tester, const AsyncData([]));
      expect(find.text('No deployments yet'), findsOneWidget);
    });

    testWidgets('error offers Retry and hides the cause', (tester) async {
      var retries = 0;
      await pumpPanel(
        tester,
        AsyncError(Exception('SENTINEL_SECRET'), StackTrace.empty),
        onRetry: () => retries++,
      );
      expect(find.textContaining('SENTINEL'), findsNothing);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
    });

    testWidgets('offline keeps data and shows its age', (tester) async {
      await pumpPanel(tester, const AsyncData(['build']), offline: true);
      expect(find.text('build'), findsOneWidget);
      expect(find.text('Offline. Last synced 3 min ago.'), findsOneWidget);
      await pumpPanel(tester, const AsyncLoading(), offline: true);
      expect(find.text('You are offline'), findsOneWidget);
    });

    testWidgets('missing permission names the operation', (tester) async {
      await pumpPanel(
        tester,
        const AsyncData(['build']),
        permission: 'read deployments',
      );
      expect(find.text('build'), findsNothing);
      expect(find.textContaining('read deployments'), findsOneWidget);
    });
  });

  testWidgets('sparkline needs two samples and names unit and range', (
    tester,
  ) async {
    Widget line(List<double> values) => Sparkline(
      values: values,
      color: Colors.green,
      metric: 'Build duration',
      unit: 's',
    );
    await pumpWidgetInApp(tester, line([41]));
    expect(find.text('No history'), findsOneWidget);
    await pumpWidgetInApp(tester, line([41, 51, 44]));
    expect(
      find.bySemanticsLabel('Build duration, last 3: 41–51 s'),
      findsOneWidget,
    );
  });

  testWidgets('search clears and select reports the choice', (tester) async {
    final queries = <String>[];
    String? chosen;
    await pumpWidgetInApp(
      tester,
      Column(
        children: [
          AppSearchField(hint: 'Search...', onChanged: queries.add),
          AppSelect<String>(
            label: 'Sort',
            value: 'name',
            options: const {'name': 'Name', 'updated': 'Last updated'},
            onChanged: (value) => chosen = value,
          ),
        ],
      ),
    );
    await tester.enterText(find.byType(TextField), 'you');
    await tester.pump();
    await tester.tap(find.byTooltip('Clear search'));
    expect(queries, ['you', '']);
    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last updated'));
    await tester.pumpAndSettle();
    expect(chosen, 'updated');
  });
}
