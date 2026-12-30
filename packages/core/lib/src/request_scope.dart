import 'dart:async';

import 'package:devdock_core/src/provider_failure.dart';

/// Lifetime of the work for one screen or workspace. Cancelled work must not
/// change anything any more.
class RequestScope {
  final Set<void Function()> _listeners = {};
  bool _active = true;

  bool get isActive => _active;

  /// Calls [listener] once on cancellation. The result removes it again, so a
  /// long-lived scope does not hold on to finished work.
  void Function() onCancel(void Function() listener) {
    if (!_active) {
      listener();
      return () {};
    }
    void entry() => listener();
    _listeners.add(entry);
    return () => _listeners.remove(entry);
  }

  void cancel() {
    if (!_active) return;
    _active = false;
    final listeners = [..._listeners];
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }

  void ensureActive() {
    if (!isActive) throw const ProviderFailure(ProviderErrorKind.canceled);
  }
}

/// Makes sure that only the newest refresh of a slot can store its result.
class RefreshCoordinator {
  final Map<String, RequestScope> _slots = {};

  /// Cancels a running refresh of the same [slot], loads, then commits.
  ///
  /// False when a newer refresh or [cancelAll] made the result stale; [commit]
  /// is not called then. Failures of a stale load are dropped as well.
  Future<bool> run<T>(
    String slot, {
    required Future<T> Function(RequestScope scope) load,
    required FutureOr<void> Function(T value) commit,
  }) async {
    _slots.remove(slot)?.cancel();
    final scope = _slots[slot] = RequestScope();
    try {
      final value = await load(scope);
      if (!scope.isActive) return false;
      await commit(value);
      return true;
    } catch (_) {
      if (!scope.isActive) return false;
      rethrow;
    } finally {
      if (identical(_slots[slot], scope)) _slots.remove(slot);
    }
  }

  /// For a workspace switch, the app lock and leaving the app.
  void cancelAll() {
    for (final scope in _slots.values) {
      scope.cancel();
    }
    _slots.clear();
  }
}
