import 'dart:ui';

import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late FakeDevice device;
  late Workspace workspace;

  /// A device with one workspace and the lock on.
  Future<void> prepare({bool appLock = true}) async {
    device = FakeDevice();
    workspace = await device.workspaces.create('Work');
    await device.settings.save(DeviceSettings(appLock: appLock));
  }

  Future<void> connect() => device.connections.connect(
    workspace.id,
    const NewConnection(
      provider: 'github',
      externalAccountId: '1',
      label: 'Account',
    ),
    sentinel,
  );

  Future<void> start(WidgetTester tester, {String? location}) async =>
      pumpHost(tester, environment: await device.start(), location: location);

  void lifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  const toBackground = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  const toForeground = [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ];

  testWidgets('starts locked and returns to the requested page', (
    tester,
  ) async {
    await prepare();
    device.auth.result = AuthResult.canceled;
    final settings = '/w/${workspace.id.value}/settings';
    await start(tester, location: settings);

    expect(find.text('DevDock is locked'), findsOneWidget);
    expect(shell, findsNothing);
    expect(find.text('Work'), findsNothing);
    expect(device.auth.requests, 1);

    device.auth.result = AuthResult.lockedOut;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Too many attempts'), findsOneWidget);
    expect(shell, findsNothing);

    device.auth.result = AuthResult.success;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(currentPath(tester), settings);
  });

  testWidgets('a link cannot get past the lock', (tester) async {
    await prepare();
    device.auth.result = AuthResult.canceled;
    await start(tester);
    await tester.binding.handlePushRoute('/w/${workspace.id.value}/projects');
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/unlock');
    expect(await tester.binding.handlePopRoute(), isFalse);
    await tester.pumpAndSettle();
    expect(shell, findsNothing);
  });

  testWidgets('locks after inactivity and closes open dialogs', (tester) async {
    await prepare();
    await start(tester, location: '/w/${workspace.id.value}/settings');
    device.auth.result = AuthResult.canceled;

    await tester.pump(const Duration(minutes: 4));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('System'), findsOneWidget);

    // The tap started the five minutes again.
    await tester.pump(const Duration(minutes: 4));
    expect(shell, findsOneWidget);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('DevDock is locked'), findsOneWidget);
    expect(find.text('System'), findsNothing);
    expect(shell, findsNothing);
  });

  for (final (name, away, locked) in [
    ('a short break keeps it open', const Duration(minutes: 4), false),
    ('a long break locks it', const Duration(minutes: 5), true),
    ('a clock set back locks it', const Duration(minutes: -1), true),
  ]) {
    testWidgets('on resume $name', (tester) async {
      await prepare();
      await start(tester);
      device.auth.result = AuthResult.canceled;

      lifecycle(tester, toBackground);
      await tester.pump();
      // Nothing readable is left for the app switcher.
      expect(find.byType(BrandMark).hitTestable(), findsOneWidget);

      device.clock.time = device.clock.time.add(away);
      lifecycle(tester, toForeground);
      await tester.pumpAndSettle();
      expect(shell, locked ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('turning the lock on or off needs proof', (tester) async {
    await prepare(appLock: false);
    await start(tester, location: '/w/${workspace.id.value}/settings');

    Future<void> toggle(AuthResult result) async {
      device.auth.result = result;
      await tester.tap(find.text('Biometric lock'));
      await tester.pumpAndSettle();
    }

    await toggle(AuthResult.notSetUp);
    expect(find.textContaining('Set up a fingerprint'), findsOneWidget);
    expect((await device.settings.load()).appLock, isFalse);

    await toggle(AuthResult.success);
    expect((await device.settings.load()).appLock, isTrue);
    expect(find.text('5 min'), findsOneWidget);

    await toggle(AuthResult.canceled);
    expect((await device.settings.load()).appLock, isTrue);
    await toggle(AuthResult.success);
    expect((await device.settings.load()).appLock, isFalse);
  });

  testWidgets('no lock is offered where the system cannot ask', (tester) async {
    await prepare(appLock: false);
    device.auth.isSupported = false;
    await start(tester, location: '/w/${workspace.id.value}/settings');
    expect(find.text('Biometric lock'), findsNothing);
    expect(find.text('Auto-lock'), findsNothing);
    expect(find.text('Read-only mode'), findsOneWidget);
  });

  testWidgets('an unavailable vault locks the data until it answers', (
    tester,
  ) async {
    await prepare(appLock: false);
    await connect();
    device.vault.isAvailable = false;
    await start(tester);
    expect(find.text('Secure storage unavailable'), findsOneWidget);
    expect(shell, findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Still not available.'), findsOneWidget);

    device.vault.isAvailable = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(shell, findsOneWidget);
    expect(await device.vault.refs(), hasLength(1));
  });

  testWidgets('the demo still opens while the vault is unavailable', (
    tester,
  ) async {
    await prepare(appLock: false);
    await connect();
    device.vault.isAvailable = false;
    await start(tester);
    await tester.tap(find.text('Try demo'));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/w/demo-ws-1/home');

    // Leaving the demo reads the live state again.
    await tester.tap(find.text('Exit demo'));
    await tester.pumpAndSettle();
    expect(find.text('Secure storage unavailable'), findsOneWidget);
  });

  testWidgets('going on without secrets asks first, then the app lock', (
    tester,
  ) async {
    await prepare();
    await connect();
    device.vault.isAvailable = false;
    device.auth.result = AuthResult.canceled;
    await start(tester);

    await tester.tap(find.text('Continue without saved access'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await device.connections.hasSecrets(), isTrue);

    await tester.tap(find.text('Continue without saved access'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(await device.connections.hasSecrets(), isFalse);
    expect(find.text('DevDock is locked'), findsOneWidget);
    expect(containerOf(tester).read(lockProvider), AppLockState.app);
  });

  testWidgets('without saved connections a missing vault changes nothing', (
    tester,
  ) async {
    await prepare(appLock: false);
    device.vault.isAvailable = false;
    await start(tester);
    expect(shell, findsOneWidget);
    expect(containerOf(tester).read(settingsProvider).appLock, isFalse);
  });
}
