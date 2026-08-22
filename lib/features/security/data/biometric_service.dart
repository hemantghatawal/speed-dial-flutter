import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Thin wrapper over local_auth. All methods degrade gracefully on devices
/// without biometric hardware.
class BiometricService {
  BiometricService([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported() &&
          await _auth.canCheckBiometrics;
    } on PlatformException {
      return false;
    }
  }

  /// Shows the system biometric prompt. Returns false on failure, cancel,
  /// or unsupported hardware — the PIN pad stays as the fallback.
  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Unlock Speed Dial',
        biometricOnly: true,
      );
    } on PlatformException {
      return false;
    }
  }
}
