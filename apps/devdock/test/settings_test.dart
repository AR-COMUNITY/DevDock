import 'dart:convert';

import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/workspaces/application/workspaces_controller.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  late FakeDevice device;
  setUp(() => device = FakeDevice());

  Future<void> openSettings(WidgetTester tester) async {
    final workspace = (await device.workspaces.all()).first;
    await pumpHost(
      tester,
      environment: await device.start(),
      location: sectionLocation(workspace.id, AppSection.settings),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a workspace created at setup survives a restart', (
    tester,
  ) async {
    await pumpHost(tester, environment: await device.start());
    await tap(tester, 'Create workspace');
    await tap(tester, 'Create');
    expect(find.textContaining('1 to 60 characters'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Work');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(shell, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpHost(tester, environment: await device.start());
    expect(currentPath(tester), endsWith('/home'));
    expect(containerOf(tester).read(workspacesProvider).single.name, 'Work');
  });

  testWidgets('the picker creates a workspace and opens it', (tester) async {
    await pumpHost(tester, location: '/w/demo-ws-1/projects');
    setWindow(tester, const Size(390, 844));
    await tester.pumpAndSettle();
    await tap(tester, 'AR Projects');
    await tap(tester, 'Create workspace');
    await tester.enterText(find.byType(TextField).last, 'personal');
    await tap(tester, 'Create');
    expect(find.textContaining('already have a workspace'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Lab');
    await tap(tester, 'Create');
    expect(find.text('Lab'), findsOneWidget);
    expect(currentPath(tester), isNot(contains('demo-ws')));
  });

  testWidgets('preferences are applied and stay after a restart', (
    tester,
  ) async {
    await device.workspaces.create('Work');
    await openSettings(tester);
    await tap(tester, 'Read-only mode');
    await tap(tester, 'Appearance');
    await tap(tester, 'Light');
    await tap(tester, 'Biometric lock');
    await tap(tester, 'Auto-lock');
    await tap(tester, '15 min');

    ThemeMode? mode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;
    expect(mode(), ThemeMode.light);

    await tester.pumpWidget(const SizedBox());
    await openSettings(tester);
    expect(mode(), ThemeMode.light);
    expect(find.text('15 min'), findsOneWidget);
    final saved = await device.settings.load();
    expect((saved.readOnly, saved.appLock), (true, true));
  });

  group('backup', () {
    Future<void> prepare(WidgetTester tester) async {
      final workspace = await device.workspaces.create('Work');
      await device.connections.connect(
        workspace.id,
        const NewConnection(
          provider: 'github',
          externalAccountId: '1',
          label: 'Account',
        ),
        sentinel,
      );
      await openSettings(tester);
    }

    testWidgets('scenarios H and J: export, then restore after confirming', (
      tester,
    ) async {
      final log = <String?>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => log.add(message);
      addTearDown(() => debugPrint = print);

      await prepare(tester);
      await tap(tester, 'Export backup');
      expect(find.textContaining('Backup saved'), findsOneWidget);
      expect(device.files.name, 'devdock-backup-2026-12-30.json');
      expect(utf8.decode(device.files.file!), isNot(contains(sentinel)));

      await tap(tester, 'Import backup');
      expect(find.textContaining('1 workspace, 0 projects'), findsOneWidget);
      await tap(tester, 'Cancel');
      expect(await device.workspaces.all(), hasLength(1));

      await tap(tester, 'Import backup');
      await tap(tester, 'Restore');
      expect(find.text('Backup restored.'), findsOneWidget);
      expect(await device.workspaces.all(), hasLength(2));
      expect(containerOf(tester).read(workspacesProvider), hasLength(2));

      debugPrint = print;
      expect(log.join('\n'), isNot(contains(sentinel)));
    });

    testWidgets('closing the file dialog does nothing', (tester) async {
      await prepare(tester);
      device.files.cancel = true;
      await tap(tester, 'Export backup');
      await tap(tester, 'Import backup');
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Restore backup?'), findsNothing);
    });

    testWidgets('unusable files are explained and change nothing', (
      tester,
    ) async {
      await prepare(tester);
      for (final (content, message) in [
        ('hello', 'not a DevDock backup'),
        ('{"format":"devdock-backup","version":99}', 'newer DevDock'),
        ('{"format":"devdock-backup","version":1}', 'damaged'),
      ]) {
        device.files.file = utf8.encode(content);
        await tap(tester, 'Import backup');
        expect(find.textContaining(message), findsOneWidget);
        expect(find.text('Restore backup?'), findsNothing);
      }
      expect(await device.workspaces.all(), hasLength(1));
    });

    testWidgets('an empty install can be restored from setup', (tester) async {
      await device.workspaces.create('Work');
      final bytes = await BackupService(device.database, device.clock).export();
      final other = FakeDevice()..files.file = bytes;
      await pumpHost(tester, environment: await other.start());
      await tap(tester, 'Import backup');
      await tap(tester, 'Restore');
      expect(shell, findsOneWidget);
      expect(find.text('Backup restored.'), findsOneWidget);
    });
  });
}
