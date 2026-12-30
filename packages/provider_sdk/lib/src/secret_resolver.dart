import 'package:devdock_core/devdock_core.dart';

/// Turns a [SessionRef] into its secret. Only the transport calls this.
abstract interface class SecretResolver {
  /// Null when the account is not connected on this device.
  Future<String?> resolve(SessionRef session);

  /// Gets and stores a new secret after the provider refused the current one.
  /// Null when this kind of account cannot do that.
  Future<String?> renew(SessionRef session);
}
