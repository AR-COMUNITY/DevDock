import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';

/// Gives the transport the secrets of connected accounts.
class VaultSecrets implements SecretResolver {
  VaultSecrets(this._connections);

  final ConnectionRepository _connections;

  @override
  Future<String?> resolve(SessionRef session) =>
      _connections.readSecret(ConnectionId(session.value));

  /// Accounts use tokens made by the person, which cannot be renewed here.
  @override
  Future<String?> renew(SessionRef session) async => null;
}
