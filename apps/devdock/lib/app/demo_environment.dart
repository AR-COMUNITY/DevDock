import 'package:devdock/app/app_environment.dart';
import 'package:devdock/features/workspaces/domain/workspace.dart';
import 'package:devdock_core/devdock_core.dart';

/// Names and clock mirror `fixtures/demo.json`; a test keeps them in sync.
AppEnvironment createDemoEnvironment() => AppEnvironment(
  mode: AppMode.demo,
  clock: FixedClock(DateTime.utc(2026, 12, 30, 3, 25)),
  workspaces: const [
    Workspace(id: WorkspaceId('demo-ws-1'), name: 'AR Projects'),
    Workspace(id: WorkspaceId('demo-ws-2'), name: 'Personal'),
    Workspace(id: WorkspaceId('demo-ws-3'), name: 'Client'),
    Workspace(id: WorkspaceId('demo-ws-4'), name: 'Playground'),
  ],
);
