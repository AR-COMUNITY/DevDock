import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Tells when the last refresh failed and how old the data is. Takes no space
/// while everything is up to date.
class OfflineNotice extends ConsumerWidget {
  const OfflineNotice(this.workspace, {super.key});

  final WorkspaceId workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncProvider(workspace));
    if (sync.failure == null) return const SizedBox.shrink();
    final age = switch (sync.lastSynced) {
      final at? => ' Last synced ${watchTime(ref).ago(at)}.',
      null => '',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: InlineNotice(
        icon: sync.isOffline ? LucideIcons.wifiOff : LucideIcons.circleAlert,
        text: sync.isOffline
            ? 'You are offline.$age'
            : "Couldn't refresh everything.$age",
        action: TextButton(
          onPressed: ref.read(syncProvider(workspace).notifier).refresh,
          child: const Text('Retry'),
        ),
      ),
    );
  }
}
