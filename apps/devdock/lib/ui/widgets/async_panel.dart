import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// One panel with its own loading, empty, error, offline and permission state,
/// so a failure in one place leaves the rest of the screen usable.
///
/// The error object is never displayed because it may hold remote data.
class AsyncPanel<T> extends StatelessWidget {
  const AsyncPanel({
    required this.value,
    required this.name,
    required this.skeleton,
    required this.builder,
    required this.onRetry,
    this.isEmpty,
    this.empty,
    this.isOffline = false,
    this.lastSynced,
    this.missingPermission,
    super.key,
  });

  final AsyncValue<T> value;

  /// Plural noun for messages, for example "deployments".
  final String name;
  final Widget skeleton;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final bool isOffline;

  /// Relative time such as "3 min ago".
  final String? lastSynced;

  /// The operation the connection is not allowed to do.
  final String? missingPermission;

  @override
  Widget build(BuildContext context) {
    if (missingPermission case final operation?) {
      return StateMessage(
        icon: LucideIcons.lock,
        title: 'No access to $name',
        message: 'This connection is missing permission to $operation.',
      );
    }
    final retry = OutlinedButton(
      onPressed: value.isLoading ? null : onRetry,
      child: const Text('Retry'),
    );
    if (!value.hasValue) {
      if (value.hasError) {
        return StateMessage(
          icon: LucideIcons.circleAlert,
          title: "Couldn't load $name",
          message: 'Check your connection, then try again.',
          action: retry,
        );
      }
      if (isOffline) {
        return StateMessage(
          icon: LucideIcons.wifiOff,
          title: 'You are offline',
          message: 'No saved $name on this device yet.',
        );
      }
      return skeleton;
    }

    final data = value.requireValue;
    final content = (isEmpty?.call(data) ?? false)
        ? empty ?? StateMessage(icon: LucideIcons.inbox, title: 'No $name yet')
        : builder(data);
    final synced = lastSynced == null ? '' : ' Last synced $lastSynced.';
    final notice = isOffline
        ? InlineNotice(icon: LucideIcons.wifiOff, text: 'Offline.$synced')
        : value.hasError
        ? InlineNotice(
            icon: LucideIcons.circleAlert,
            text: "Couldn't refresh $name.$synced",
            action: TextButton(
              onPressed: value.isLoading ? null : onRetry,
              child: const Text('Retry'),
            ),
          )
        : null;
    if (notice == null) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        notice,
        const SizedBox(height: AppSpacing.md),
        content,
      ],
    );
  }
}
