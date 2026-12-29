import 'package:devdock_core/devdock_core.dart';

/// The vault could not be reached, is locked, or refused the operation.
///
/// Carries no cause: errors from the system may repeat the secret.
final class VaultException implements Exception {
  const VaultException();

  @override
  String toString() => 'VaultException';
}

/// System storage for secrets. Every method throws [VaultException] on
/// failure; there is no plaintext fallback.
abstract interface class SecretVault {
  /// Succeeds only when the vault can be read right now.
  Future<void> check();

  Future<void> write(SecretRef ref, String secret);

  Future<String?> read(SecretRef ref);

  Future<void> delete(SecretRef ref);

  /// Every reference stored by DevDock, for orphan cleanup.
  Future<Set<SecretRef>> refs();
}

/// Keeps secrets in memory. For tests and the demo, never for live data.
class MemoryVault implements SecretVault {
  final Map<SecretRef, String> _secrets = {};

  /// Makes every call fail, like a locked keychain.
  bool isAvailable = true;

  void _ensure() {
    if (!isAvailable) throw const VaultException();
  }

  @override
  Future<void> check() async => _ensure();

  @override
  Future<void> write(SecretRef ref, String secret) async {
    _ensure();
    _secrets[ref] = secret;
  }

  @override
  Future<String?> read(SecretRef ref) async {
    _ensure();
    return _secrets[ref];
  }

  @override
  Future<void> delete(SecretRef ref) async {
    _ensure();
    _secrets.remove(ref);
  }

  @override
  Future<Set<SecretRef>> refs() async {
    _ensure();
    return _secrets.keys.toSet();
  }
}
