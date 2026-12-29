import 'dart:async';

import 'package:devdock/app/providers.dart';
import 'package:devdock/features/errors/presentation/message_screen.dart';
import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Text for a failed proof, or null when there is nothing to explain.
String? authMessage(AuthResult result) => switch (result) {
  AuthResult.success || AuthResult.canceled => null,
  AuthResult.failed => 'That did not work. Try again.',
  AuthResult.lockedOut =>
    'Too many attempts. Unlock your device first, then try again.',
  AuthResult.notSetUp =>
    'Set up a fingerprint, face or screen lock on this device first.',
};

class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Locked in the background: wait until the person is back.
      final visible =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed ||
          WidgetsBinding.instance.lifecycleState == null;
      if (visible && ref.read(lockProvider) == AppLockState.app) {
        unawaited(_unlock());
      }
    });
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      error = await action();
    } on Exception {
      error = 'That did not work. Try again.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  LockController get _lock => ref.read(lockProvider.notifier);

  Future<void> _unlock() => _run(() async => authMessage(await _lock.unlock()));

  Future<void> _retry() => _run(
    () async => await _lock.retryVault() ? null : 'Still not available.',
  );

  Future<void> _forget() async {
    final confirmed = await showConfirm(
      context,
      title: 'Continue without saved access?',
      message:
          'Projects stay on this device. Every service must be connected '
          'again with a new token.',
      confirmLabel: 'Continue',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(() async {
      await _lock.forgetSecrets();
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vault = ref.watch(lockProvider) == AppLockState.vault;
    final demo = ref.watch(demoControlsProvider).enter;
    return MessageScreen(
      title: vault ? 'Secure storage unavailable' : 'DevDock is locked',
      message: vault
          ? 'DevDock cannot read its tokens from the system keychain. Unlock '
                'or start the keychain, then retry. Nothing was deleted.'
          : 'Confirm that it is you to continue.',
      actions: [
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(_error!, style: TextStyle(color: context.colors.error)),
          ),
        if (vault) ...[
          FilledButton(
            onPressed: _busy ? null : _retry,
            child: const Text('Retry'),
          ),
          OutlinedButton(
            onPressed: _busy ? null : _forget,
            child: const Text('Continue without saved access'),
          ),
          if (demo != null)
            OutlinedButton(onPressed: demo, child: const Text('Try demo')),
        ] else
          FilledButton(
            onPressed: _busy ? null : _unlock,
            child: const Text('Unlock'),
          ),
      ],
    );
  }
}
