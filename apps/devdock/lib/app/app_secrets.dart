import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';

/// Secrets of the saved accounts, and of one that is being connected. The
/// latter is only kept in memory until it is saved or withdrawn.
class AppSecrets implements SecretResolver {
  AppSecrets(this._connections, {this._fallback});

  final ConnectionRepository _connections;

  /// Stands in for every saved account without a secret. Demo only.
  final String? _fallback;
  final Map<ConnectionId, String> _pending = {};

  /// A session to check [secret] with, before anything is saved.
  ConnectionId offer(String secret) {
    final id = ConnectionId('pending-${randomId()}');
    _pending[id] = secret;
    return id;
  }

  void withdraw(ConnectionId id) => _pending.remove(id);

  @override
  Future<String?> resolve(SessionRef session) async {
    final id = ConnectionId(session.value);
    if (_pending[id] case final secret?) return secret;
    if (id.value.startsWith('pending-')) return null;
    return await _connections.readSecret(id) ?? _fallback;
  }

  /// The tokens that can be entered so far cannot be renewed.
  @override
  Future<String?> renew(SessionRef session) async => null;
}
