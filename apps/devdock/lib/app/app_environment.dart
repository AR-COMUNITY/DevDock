import 'package:devdock/features/workspaces/domain/workspace.dart';
import 'package:devdock_core/devdock_core.dart';

enum AppMode { live, demo }

/// Everything that differs between the live app and the demo.
///
/// Switching environments rebuilds the whole provider scope, so no state is
/// shared between live and demo.
final class AppEnvironment {
  const AppEnvironment({
    required this.mode,
    required this.clock,
    required this.workspaces,
  });

  const AppEnvironment.live()
    : mode = AppMode.live,
      clock = const SystemClock(),
      workspaces = const [];

  final AppMode mode;
  final Clock clock;
  final List<Workspace> workspaces;

  bool get isDemo => mode == AppMode.demo;
}
