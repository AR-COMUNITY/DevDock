import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Fingerprint, face or the screen lock of the device. local_auth has no
/// Linux implementation, so the app lock is not offered there.
class OsDeviceAuth implements DeviceAuth {
  final _auth = LocalAuthentication();

  @override
  bool get isSupported => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.windows ||
    TargetPlatform.macOS => true,
    _ => false,
  };

  @override
  Future<AuthResult> authenticate(String reason) async {
    if (!isSupported) return AuthResult.notSetUp;
    try {
      return await _auth.authenticate(localizedReason: reason)
          ? AuthResult.success
          : AuthResult.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.authInProgress => AuthResult.canceled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => AuthResult.lockedOut,
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware => AuthResult.notSetUp,
        _ => AuthResult.failed,
      };
    }
  }
}
