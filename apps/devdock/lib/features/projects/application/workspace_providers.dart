import 'dart:async';

import 'package:devdock/app/providers.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Projects, environments, links and builds of one workspace.
final workspaceDataProvider = StreamProvider.autoDispose
    .family<WorkspaceData, WorkspaceId>(
      (ref, workspace) =>
          WorkspaceDataRepository(ref.watch(databaseProvider)).watch(workspace),
    );

final projectCountsProvider = StreamProvider.autoDispose<Map<WorkspaceId, int>>(
  (ref) =>
      WorkspaceDataRepository(ref.watch(databaseProvider)).watchProjectCounts(),
);

final activityProvider = StreamProvider.autoDispose
    .family<List<ActivityEvent>, WorkspaceId>(
      (ref, workspace) =>
          ref.watch(activityRepositoryProvider).watchIn(workspace),
    );

final projectRepositoryProvider = Provider<ProjectRepository>(
  (ref) =>
      ProjectRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final resourceRepositoryProvider = Provider<ResourceRepository>(
  (ref) =>
      ResourceRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) =>
      ActivityRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

/// The current time for labels such as "2 min ago". Moves once a minute.
final nowProvider = NotifierProvider.autoDispose<_NowController, DateTime>(
  _NowController.new,
);

class _NowController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    if (clock is! FixedClock) {
      final timer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => state = clock.now(),
      );
      ref.onDispose(timer.cancel);
    }
    return clock.now();
  }
}

/// Scroll offsets by place, kept while the app runs.
final scrollMemoryProvider = Provider<Map<String, double>>((ref) => {});
