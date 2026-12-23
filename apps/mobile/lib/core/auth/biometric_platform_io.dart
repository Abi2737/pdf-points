import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

final _localAuth = LocalAuthentication();

Future<bool> platformIsBiometricAvailable() async {
  try {
    final supported = await _localAuth.isDeviceSupported();
    if (!supported) return false;
    final canCheck = await _localAuth.canCheckBiometrics;
    if (!canCheck) return false;
    final available = await _localAuth.getAvailableBiometrics();
    return available.isNotEmpty;
  } catch (e) {
    debugPrint('Biometric availability check failed: $e');
    return false;
  }
}

Future<String?> platformEnrollBiometric({
  required String uid,
  required String displayName,
  required String email,
  required String reason,
}) async {
  try {
    final ok = await _localAuth.authenticate(
      localizedReason: reason,
      biometricOnly: true,
      persistAcrossBackgrounding: true,
    );
    return ok ? 'native:$uid' : null;
  } catch (e) {
    debugPrint('Biometric enrollment failed: $e');
    return null;
  }
}

Future<bool> platformAuthenticateBiometric({
  required String credentialId,
  required String reason,
}) async {
  try {
    return await _localAuth.authenticate(
      localizedReason: reason,
      biometricOnly: true,
      persistAcrossBackgrounding: true,
    );
  } catch (e) {
    debugPrint('Biometric authentication failed: $e');
    return false;
  }
}
