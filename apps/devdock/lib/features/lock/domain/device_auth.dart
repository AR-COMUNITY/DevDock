enum AuthResult {
  success,
  canceled,
  failed,

  /// Too many attempts. The device decides when to allow another one.
  lockedOut,

  /// The device has no fingerprint, face or screen lock set up.
  notSetUp,
}

/// Asks the person to prove that this is their device.
abstract interface class DeviceAuth {
  /// Whether this platform can ask at all.
  bool get isSupported;

  Future<AuthResult> authenticate(String reason);
}

/// Answers without asking. For the demo and tests.
class FakeDeviceAuth implements DeviceAuth {
  FakeDeviceAuth({this.isSupported = true, this.result = AuthResult.success});

  @override
  bool isSupported;
  AuthResult result;
  int requests = 0;

  @override
  Future<AuthResult> authenticate(String reason) async {
    requests++;
    return result;
  }
}
