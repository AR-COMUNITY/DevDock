import 'dart:math';

/// Opaque local IDs. Never derived from names, domains or provider IDs.
extension type const WorkspaceId(String value) {}

extension type const ProjectId(String value) {}

extension type const EnvironmentId(String value) {}

extension type const ConnectionId(String value) {}

extension type const ResourceId(String value) {}

/// Points to a secret in the vault. Safe to store, useless on its own.
extension type const SecretRef(String value) {}

typedef IdGenerator = String Function();

final _random = Random.secure();

/// 128 random bits as hex.
String randomId() => [
  for (var i = 0; i < 16; i++)
    _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
].join();

/// Handle of a signed-in account. Only the transport can turn it into a
/// secret; adapters and widgets just pass it on.
extension type const SessionRef._(String value) {
  SessionRef.of(ConnectionId connection) : this._(connection.value);
}
