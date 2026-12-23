import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/auth_repository.dart';
import 'demo_seed_data.dart';

const _kDemoAvatarKey = 'pdf_points_mobile_demo_avatar_v2';

class LocalDemoAuthRepository implements AuthRepository {
  AppUser? _user = kDemoInstructorUser;
  bool _loadedAvatar = false;
  final _ctrl = StreamController<AppUser?>.broadcast();

  @override
  AppUser? get currentUser => _user;

  Future<void> _loadSavedAvatar() async {
    if (_loadedAvatar) return;
    _loadedAvatar = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_kDemoAvatarKey);
      if (savedUrl != null && savedUrl.isNotEmpty && _user != null) {
        _user = _user!.copyWith(photoUrl: savedUrl);
      }
    } catch (_) {}
  }

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield _user;
    final before = _user;
    await _loadSavedAvatar();
    if (_user != before) {
      yield _user;
    }
    yield* _ctrl.stream;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _user = kDemoInstructorUser.copyWith(email: email);
    _ctrl.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    if (FormValidators.looksLikePhone(trimmed)) {
      _user = kDemoInstructorUser.copyWith(
        phone: FormValidators.normalizePhone(trimmed),
      );
      _ctrl.add(_user);
      return _user!;
    }
    return signInWithEmail(email: trimmed, password: password);
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    _user = kDemoInstructorUser;
    _ctrl.add(_user);
    return _user;
  }

  @override
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) async {
    _user = kDemoInstructorUser.copyWith(
      firstName: FormValidators.normalizeName(firstName),
      lastName: FormValidators.normalizeName(lastName),
      phone: FormValidators.normalizePhone(phone),
      email: email.trim(),
    );
    _ctrl.add(_user);
    return _user!;
  }

  @override
  Future<String?> updateProfilePhoto({required Uint8List bytes}) async {
    final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    _user = (_user ?? kDemoInstructorUser).copyWith(photoUrl: dataUri);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kDemoAvatarKey, dataUri);
    } catch (_) {}
    _ctrl.add(_user);
    return dataUri;
  }

  @override
  Future<void> updateSelfProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    final current = _user ?? kDemoInstructorUser;
    _user = current.copyWith(
      firstName: FormValidators.normalizeName(firstName),
      lastName: FormValidators.normalizeName(lastName),
      phone: phone?.trim().isEmpty ?? true
          ? null
          : FormValidators.normalizePhone(phone!),
    );
    _ctrl.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _ctrl.add(null);
  }
}
