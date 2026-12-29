import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/router.dart';
import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/workspaces/application/workspaces_controller.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Moves between the live app and the demo. Null means not available.
final class DemoControls {
  const DemoControls({this.enter, this.exit});

  final VoidCallback? enter;
  final VoidCallback? exit;
}

/// Overridden by the app host. Reading it without an override is a bug.
final appEnvironmentProvider = Provider<AppEnvironment>(
  (ref) => throw StateError('appEnvironmentProvider must be overridden'),
);

final demoControlsProvider = Provider<DemoControls>(
  (ref) => const DemoControls(),
);

/// Location to open instead of the one requested by the platform.
final initialLocationProvider = Provider<String?>((ref) => null);

final clockProvider = Provider<Clock>(
  (ref) => ref.watch(appEnvironmentProvider).clock,
);

final databaseProvider = Provider<AppDatabase>(
  (ref) => ref.watch(appEnvironmentProvider).database,
);

final connectionRepositoryProvider = Provider<ConnectionRepository>(
  (ref) => ConnectionRepository(
    ref.watch(databaseProvider),
    ref.watch(appEnvironmentProvider).vault,
  ),
);

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref
    ..listen(workspacesProvider, (_, _) => refresh.value++)
    ..listen(lockProvider, (_, _) => refresh.value++);
  final router = createRouter(
    workspaces: () => ref.read(workspacesProvider),
    isLocked: () => ref.read(lockProvider) != AppLockState.unlocked,
    refresh: refresh,
    initialLocation: ref.watch(initialLocationProvider),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
