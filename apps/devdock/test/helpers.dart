import 'package:devdock/app/app.dart';
import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/app_secrets.dart';
import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/app/shell/app_shell.dart';
import 'package:devdock/features/backup/application/backup_files.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Looks like a token but is not one. It must never leave the vault.
const sentinel = 'devdock_fake_sentinel_3f9a7c';

/// A clock that only moves when told to.
class ManualClock implements Clock {
  DateTime time = DateTime.utc(2026, 12, 30, 3, 25);

  @override
  DateTime now() => time;
}

/// Live app on an in-memory database with fake system services.
class FakeDevice {
  FakeDevice() {
    addTearDown(database.close);
  }

  final database = AppDatabase.memory();
  final vault = MemoryVault();
  final auth = FakeDeviceAuth();
  final files = MemoryBackupFiles();
  final clock = ManualClock();

  late final workspaces = WorkspaceRepository(database, clock);
  late final connections = ConnectionRepository(database, vault);
  late final settings = DeviceSettingsRepository(database);

  /// Everything opened in the browser.
  final List<Uri> links = [];
  late final secrets = AppSecrets(connections);

  /// Like a fresh start of the app.
  Future<AppEnvironment> start({ProviderRegistry? providers}) =>
      AppEnvironment.load(
        mode: AppMode.live,
        clock: clock,
        idleClock: clock,
        database: database,
        vault: vault,
        deviceAuth: auth,
        backupFiles: files,
        secrets: secrets,
        providers: providers,
        openLink: (link) async {
          links.add(link);
          return true;
        },
      );
}

Future<AppEnvironment> emptyLive() => FakeDevice().start();

void setWindow(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<void> pumpHost(
  WidgetTester tester, {
  AppEnvironment? environment,
  String? location,
}) async {
  final initial = environment ?? await createDemoEnvironment();
  await tester.pumpWidget(
    DevDockHost(initial: initial, initialLocation: location),
  );
  await tester.pumpAndSettle();
}

ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(Navigator).first),
  listen: false,
);

String currentPath(WidgetTester tester) =>
    containerOf(tester)
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

/// Like following a link inside the app.
void goTo(WidgetTester tester, String location) =>
    containerOf(tester).read(routerProvider).go(location);

final shell = find.byType(AppShell);

/// Taps a text or a finder, wherever it is on the page.
Future<void> tap(WidgetTester tester, Object target) async {
  final finder = switch (target) {
    final String text => find.text(text),
    final Finder finder => finder,
    _ => throw ArgumentError.value(target),
  };
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(MergeSemantics),
  ),
  matching: find.byType(TextField),
);

Finder menuOf(String name) => find.byTooltip('Actions for $name');
