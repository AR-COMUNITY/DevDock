import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/router.dart';
import 'package:devdock/features/workspaces/domain/workspace.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

final workspacesProvider = Provider<List<Workspace>>(
  (ref) => ref.watch(appEnvironmentProvider).workspaces,
);

final routerProvider = Provider<GoRouter>((ref) {
  final router = createRouter(
    workspaces: ref.watch(workspacesProvider),
    initialLocation: ref.watch(initialLocationProvider),
  );
  ref.onDispose(router.dispose);
  return router;
});
