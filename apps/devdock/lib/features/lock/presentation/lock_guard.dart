import 'dart:async';

import 'package:devdock/app/providers.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Locks after inactivity and covers the content while the app is in the
/// background. Only active while the app lock is on.
class LockGuard extends ConsumerStatefulWidget {
  const LockGuard({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LockGuard> createState() => _LockGuardState();
}

class _LockGuardState extends ConsumerState<LockGuard> {
  late final AppLifecycleListener _lifecycle;
  late DateTime _lastActivity = _now;
  Timer? _timer;
  bool _covered = false;

  DateTime get _now => ref.read(appEnvironmentProvider).idleClock.now();
  Duration get _limit => ref.read(settingsProvider).autoLock;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onStateChange);
    HardwareKeyboard.instance.addHandler(_onKey);
    _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    _lifecycle.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent _) {
    _restart();
    return false;
  }

  void _restart() {
    _timer?.cancel();
    if (!ref.read(settingsProvider).appLock) return;
    _lastActivity = _now;
    _timer = Timer(_limit, ref.read(lockProvider.notifier).lock);
  }

  void _onStateChange(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Timers stop while the device sleeps, so the clock decides. A clock
      // that went backwards counts as expired.
      final idle = _now.difference(_lastActivity);
      if (idle >= _limit || idle.isNegative) {
        ref.read(lockProvider.notifier).lock();
      } else {
        _restart();
      }
    }
    final desktop = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => false,
      _ => true,
    };
    // On desktop, inactive only means that another window has the focus.
    final visible =
        state == AppLifecycleState.resumed ||
        (desktop && state == AppLifecycleState.inactive);
    if (_covered == visible) setState(() => _covered = !visible);
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(settingsProvider, (_, _) => _restart())
      ..listen(lockProvider, (_, state) {
        if (state == AppLockState.unlocked) _restart();
      });
    final appLock = ref.watch(settingsProvider.select((s) => s.appLock));
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restart(),
      onPointerHover: (_) => _restart(),
      onPointerSignal: (_) => _restart(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_covered && appLock)
            ColoredBox(
              color: context.colors.background,
              child: const Center(child: BrandMark()),
            ),
        ],
      ),
    );
  }
}
