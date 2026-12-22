import 'dart:js_interop';

@JS('__pdfPointsPwa')
external _PdfPointsBiometricBridge? get _bridge;

extension type _PdfPointsBiometricBridge._(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> isBiometricAvailable();
  external JSPromise<JSString> registerBiometric(
    String uid,
    String displayName,
    String email,
  );
  external JSPromise<JSBoolean> authenticateBiometric(
    String credentialIdB64Url,
  );
}

Future<bool> platformIsBiometricAvailable() async {
  try {
    final bridge = _bridge;
    if (bridge == null) return false;
    final res = await bridge.isBiometricAvailable().toDart;
    return res.toDart;
  } catch (_) {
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
    final bridge = _bridge;
    if (bridge == null) return null;
    final res = await bridge.registerBiometric(uid, displayName, email).toDart;
    final credId = res.toDart.trim();
    return credId.isEmpty ? null : credId;
  } catch (_) {
    return null;
  }
}

Future<bool> platformAuthenticateBiometric({
  required String credentialId,
  required String reason,
}) async {
  try {
    final bridge = _bridge;
    if (bridge == null) return false;
    final res = await bridge.authenticateBiometric(credentialId).toDart;
    return res.toDart;
  } catch (_) {
    return false;
  }
}
