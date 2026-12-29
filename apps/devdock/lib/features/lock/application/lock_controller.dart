import 'package:devdock/app/providers.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLockState {
  unlocked,

  /// Waiting for the fingerprint, face or screen lock.
  app,

  /// Saved connections exist but the system vault does not answer.
  vault,
}

final lockProvider = NotifierProvider<LockController, AppLockState>(
  LockController.new,
);

class LockController extends Notifier<AppLockState> {
  @override
  AppLockState build() => ref.watch(appEnvironmentProvider).vaultFailed
      ? AppLockState.vault
      : _appLock;

  AppLockState get _appLock => ref.read(settingsProvider).appLock
      ? AppLockState.app
      : AppLockState.unlocked;

  DeviceAuth get _auth => ref.read(appEnvironmentProvider).deviceAuth;

  /// Does nothing unless the app lock is on.
  void lock() {
    if (state == AppLockState.unlocked) state = _appLock;
  }

  Future<AuthResult> unlock() async {
    final result = await _auth.authenticate('Unlock DevDock');
    if (ref.mounted &&
        state == AppLockState.app &&
        result == AuthResult.success) {
      state = AppLockState.unlocked;
    }
    return result;
  }

  /// Turning the lock on or off needs the same proof as unlocking.
  Future<AuthResult> setAppLock({required bool enabled}) async {
    final result = await _auth.authenticate(
      enabled ? 'Turn on Biometric lock' : 'Turn off Biometric lock',
    );
    if (ref.mounted && result == AuthResult.success) {
      await ref
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(appLock: enabled));
    }
    return result;
  }

  /// False when the vault still does not answer.
  Future<bool> retryVault() async {
    try {
      await ref.read(connectionRepositoryProvider).reconcile();
    } on VaultException {
      return false;
    }
    if (ref.mounted) state = _appLock;
    return true;
  }

  /// Opens the app without the secrets. Every account must be linked again.
  Future<void> forgetSecrets() async {
    await ref.read(connectionRepositoryProvider).forgetSecrets();
    if (ref.mounted) state = _appLock;
  }
}
