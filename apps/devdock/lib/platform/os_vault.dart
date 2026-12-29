import 'dart:async';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_linux_secret_service/flutter_secure_storage_linux_secret_service.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';

/// Keystore, Keychain, Credential Manager or Secret Service.
class OsVault implements SecretVault {
  OsVault({this.timeout = const Duration(minutes: 2)}) {
    _resetLinux();
  }

  /// Long enough to type a keyring password, short enough to never hang.
  final Duration timeout;

  static const _prefix = 'devdock.secret.';

  static const _storage = FlutterSecureStorage(
    // The default wipes every secret after one failed read.
    aOptions: AndroidOptions(resetOnError: false),
    // The data protection keychain needs a provisioning profile.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  Future<void> _last = Future.value();

  /// One call at a time: the Linux implementation keeps all secrets in one
  /// item and rewrites it, so parallel writes would lose each other.
  Future<T> _run<T>(Future<T> Function() call) {
    final result = _last.then((_) async {
      try {
        return await call().timeout(timeout);
      } catch (_) {
        // The cause is dropped on purpose: it may repeat the secret.
        _resetLinux();
        throw const VaultException();
      }
    });
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// The Linux implementation remembers a failed start forever. A new instance
  /// lets Retry work once the keyring is there.
  static void _resetLinux() {
    if (defaultTargetPlatform != TargetPlatform.linux) return;
    FlutterSecureStoragePlatform.instance =
        FlutterSecureStorageLinuxSecretService()..migrateLegacyData = false;
  }

  @override
  Future<void> check() => _run(() => _storage.containsKey(key: _prefix));

  @override
  Future<void> write(SecretRef ref, String secret) =>
      _run(() => _storage.write(key: '$_prefix${ref.value}', value: secret));

  @override
  Future<String?> read(SecretRef ref) =>
      _run(() => _storage.read(key: '$_prefix${ref.value}'));

  @override
  Future<void> delete(SecretRef ref) =>
      _run(() => _storage.delete(key: '$_prefix${ref.value}'));

  @override
  Future<Set<SecretRef>> refs() => _run(
    () async => {
      for (final key in (await _storage.readAll()).keys)
        if (key.startsWith(_prefix)) SecretRef(key.substring(_prefix.length)),
    },
  );
}
