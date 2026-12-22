import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/camp_models.dart';
import 'biometric_platform_helper.dart';

const _kBioUidKey = 'pdf_bio_enabled_uid_v1';
const _kBioCredKey = 'pdf_bio_credential_id_v1';
const _kBioNameKey = 'pdf_bio_user_name_v1';
const _kBioEmailKey = 'pdf_bio_user_email_v1';
const _kBioPhotoKey = 'pdf_bio_user_photo_v1';

/// Platform abstraction over WebAuthn (PWA Web) and local_auth (Android/iOS),
/// injectable in tests via [biometricPlatformAdapterProvider].
abstract class BiometricPlatformAdapter {
  Future<bool> isAvailable();
  Future<String?> enroll({
    required String uid,
    required String displayName,
    required String email,
    required String reason,
  });
  Future<bool> authenticate({
    required String credentialId,
    required String reason,
  });
}

class DefaultBiometricPlatformAdapter implements BiometricPlatformAdapter {
  const DefaultBiometricPlatformAdapter();

  @override
  Future<bool> isAvailable() => platformIsBiometricAvailable();

  @override
  Future<String?> enroll({
    required String uid,
    required String displayName,
    required String email,
    required String reason,
  }) =>
      platformEnrollBiometric(
        uid: uid,
        displayName: displayName,
        email: email,
        reason: reason,
      );

  @override
  Future<bool> authenticate({
    required String credentialId,
    required String reason,
  }) =>
      platformAuthenticateBiometric(
        credentialId: credentialId,
        reason: reason,
      );
}

final biometricPlatformAdapterProvider = Provider<BiometricPlatformAdapter>(
  (ref) => const DefaultBiometricPlatformAdapter(),
);

class BiometricState {
  final bool isInitialized;
  final bool isSupported;
  final String? enabledUid;
  final String? credentialId;
  final bool isLocked;
  final String? cachedName;
  final String? cachedEmail;
  final String? cachedPhotoUrl;

  const BiometricState({
    this.isInitialized = false,
    this.isSupported = false,
    this.enabledUid,
    this.credentialId,
    this.isLocked = false,
    this.cachedName,
    this.cachedEmail,
    this.cachedPhotoUrl,
  });

  bool isEnabledFor(String? uid) {
    return uid != null &&
        uid.isNotEmpty &&
        enabledUid == uid &&
        (credentialId?.isNotEmpty ?? false);
  }

  bool isLockedFor(String? uid) => isLocked && isEnabledFor(uid);

  BiometricState copyWith({
    bool? isInitialized,
    bool? isSupported,
    String? enabledUid,
    bool clearEnabledUid = false,
    String? credentialId,
    bool clearCredentialId = false,
    bool? isLocked,
    String? cachedName,
    bool clearCachedName = false,
    String? cachedEmail,
    bool clearCachedEmail = false,
    String? cachedPhotoUrl,
    bool clearCachedPhotoUrl = false,
  }) {
    return BiometricState(
      isInitialized: isInitialized ?? this.isInitialized,
      isSupported: isSupported ?? this.isSupported,
      enabledUid: clearEnabledUid ? null : (enabledUid ?? this.enabledUid),
      credentialId:
          clearCredentialId ? null : (credentialId ?? this.credentialId),
      isLocked: isLocked ?? this.isLocked,
      cachedName: clearCachedName ? null : (cachedName ?? this.cachedName),
      cachedEmail: clearCachedEmail ? null : (cachedEmail ?? this.cachedEmail),
      cachedPhotoUrl:
          clearCachedPhotoUrl ? null : (cachedPhotoUrl ?? this.cachedPhotoUrl),
    );
  }
}

class BiometricController extends StateNotifier<BiometricState> {
  final BiometricPlatformAdapter _adapter;

  BiometricController(this._adapter) : super(const BiometricState()) {
    _init();
  }

  Future<void> _init() async {
    var supported = false;
    String? uid;
    String? cred;
    String? name;
    String? email;
    String? photo;

    try {
      supported = await _adapter.isAvailable();
    } catch (_) {
      supported = false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      uid = prefs.getString(_kBioUidKey);
      cred = prefs.getString(_kBioCredKey);
      name = prefs.getString(_kBioNameKey);
      email = prefs.getString(_kBioEmailKey);
      photo = prefs.getString(_kBioPhotoKey);
    } catch (_) {}

    final hasSaved =
        (uid?.isNotEmpty ?? false) && (cred?.isNotEmpty ?? false);
    if (!mounted) return;
    state = BiometricState(
      isInitialized: true,
      isSupported: supported,
      enabledUid: hasSaved ? uid : null,
      credentialId: hasSaved ? cred : null,
      // Lock on fresh app start when biometrics is enabled on this device
      isLocked: hasSaved && supported,
      cachedName: name,
      cachedEmail: email,
      cachedPhotoUrl: photo,
    );
  }

  /// Enrolls Fingerprint / Face ID for [user] and persists the hardware credential ID locally.
  /// Returns `true` if biometric verification succeeded and lock is now enabled.
  Future<bool> enableForUser(AppUser user, {required String reason}) async {
    final credId = await _adapter.enroll(
      uid: user.uid,
      displayName: user.fullName.isEmpty ? user.email : user.fullName,
      email: user.email,
      reason: reason,
    );
    if (credId == null || credId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kBioUidKey, user.uid);
      await prefs.setString(_kBioCredKey, credId);
      await prefs.setString(_kBioNameKey, user.fullName);
      await prefs.setString(_kBioEmailKey, user.email);
      if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
        await prefs.setString(_kBioPhotoKey, user.photoUrl!);
      } else {
        await prefs.remove(_kBioPhotoKey);
      }
    } catch (_) {}

    if (!mounted) return true;
    state = state.copyWith(
      isInitialized: true,
      isSupported: true,
      enabledUid: user.uid,
      credentialId: credId,
      isLocked: false,
      cachedName: user.fullName,
      cachedEmail: user.email,
      cachedPhotoUrl: user.photoUrl,
      clearCachedPhotoUrl: user.photoUrl == null || user.photoUrl!.isEmpty,
    );
    return true;
  }

  /// Disables Fingerprint / Face ID on this device.
  Future<void> disable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kBioUidKey);
      await prefs.remove(_kBioCredKey);
      await prefs.remove(_kBioNameKey);
      await prefs.remove(_kBioEmailKey);
      await prefs.remove(_kBioPhotoKey);
    } catch (_) {}

    if (!mounted) return;
    state = state.copyWith(
      clearEnabledUid: true,
      clearCredentialId: true,
      isLocked: false,
      clearCachedName: true,
      clearCachedEmail: true,
      clearCachedPhotoUrl: true,
    );
  }

  /// Locks the active session so the LoginScreen shows the 1-tap Biometric Quick Unlock card
  /// without signing out of Firebase (works 100% offline and for Google + Email/Phone accounts).
  Future<void> lockNow(AppUser user) async {
    if (!state.isEnabledFor(user.uid)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kBioNameKey, user.fullName);
      await prefs.setString(_kBioEmailKey, user.email);
      if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
        await prefs.setString(_kBioPhotoKey, user.photoUrl!);
      }
    } catch (_) {}

    if (!mounted) return;
    state = state.copyWith(
      isLocked: true,
      cachedName: user.fullName,
      cachedEmail: user.email,
      cachedPhotoUrl: user.photoUrl,
    );
  }

  /// Prompts the OS / browser Fingerprint / Face ID sensor and unlocks the session on success.
  Future<bool> unlockWithBiometrics({required String reason}) async {
    final credId = state.credentialId;
    if (credId == null || credId.isEmpty) return false;
    final ok = await _adapter.authenticate(
      credentialId: credId,
      reason: reason,
    );
    if (ok && mounted) {
      state = state.copyWith(isLocked: false);
    }
    return ok;
  }

  /// Clears lock state when performing a full account sign-out / account switch.
  Future<void> clearOnFullSignOut() => disable();
}

final biometricControllerProvider =
    StateNotifierProvider<BiometricController, BiometricState>((ref) {
  final adapter = ref.watch(biometricPlatformAdapterProvider);
  return BiometricController(adapter);
});
