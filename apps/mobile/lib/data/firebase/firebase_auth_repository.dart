import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/auth_repository.dart';
import 'firebase_doc_helpers.dart';
import 'firebase_user_doc_stream.dart';

class FirebaseAuthRepository implements AuthRepository {
  /// Web OAuth Client ID (`client_type: 3` from `google-services.json`),
  /// required by Android Credential Manager (`google_sign_in` v7) to mint
  /// an `idToken` accepted by Firebase Auth without leaving the app.
  static const _googleServerClientId =
      '896323058310-jpff69e1ssekjliikcr5j4vdjatfmkbl.apps.googleusercontent.com';
  static Future<void>? _googleSignInInitFuture;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final VoidCallback? onAccountDeleted;
  AppUser? _cached;
  bool _isRegistering = false;

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? db,
    FirebaseStorage? storage,
    this.onAccountDeleted,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  @override
  AppUser? get currentUser => _cached;

  @override
  Stream<AppUser?> watchCurrentUser() {
    return _auth.authStateChanges().switchMapUser(
      _db,
      _auth,
      (u) => _cached = u,
      onAccountDeleted: onAccountDeleted,
      isRegistering: () => _isRegistering,
    );
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _syncFirebaseUserProfile(cred.user!);
  }

  @override
  Future<AppUser> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    if (!FormValidators.looksLikePhone(trimmed)) {
      return signInWithEmail(email: trimmed, password: password);
    }
    final phoneHash = FormValidators.hashCanonicalPhone(trimmed);
    if (phoneHash.isEmpty) {
      throw const FormatException('PHONE_NOT_FOUND');
    }
    final snap = await _db.collection('phoneLookup').doc(phoneHash).get();
    final data = snap.data();
    final email = (data?['email'] as String?)?.trim() ?? '';
    if (!snap.exists || email.isEmpty) {
      throw const FormatException('PHONE_NOT_FOUND');
    }
    final provider = (data?['authProvider'] as String?) ?? 'password';
    try {
      return await signInWithEmail(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (provider == 'google' &&
          (e.code == 'invalid-credential' ||
              e.code == 'wrong-password' ||
              e.code == 'user-not-found')) {
        throw const FormatException('GOOGLE_ONLY_ACCOUNT');
      }
      rethrow;
    }
  }

  String _resolveAuthProvider(User? fbUser) {
    final providers =
        fbUser?.providerData.map((p) => p.providerId).toSet() ?? const {};
    if (providers.contains('password')) return 'password';
    if (providers.contains('google.com')) return 'google';
    return 'password';
  }

  Future<void> _syncPhoneLookup({
    required String uid,
    required String email,
    required String? newPhone,
    String? oldPhone,
    required String authProvider,
  }) async {
    final newHash = FormValidators.hashCanonicalPhone(newPhone ?? '');
    final oldHash = FormValidators.hashCanonicalPhone(oldPhone ?? '');

    if (newHash.isNotEmpty) {
      final newRef = _db.collection('phoneLookup').doc(newHash);
      final existing = await newRef.get();
      if (existing.exists && existing.data()?['uid'] != uid) {
        throw const FormatException('PHONE_ALREADY_IN_USE');
      }
      await newRef.set({
        'uid': uid,
        'email': email.trim(),
        'authProvider': authProvider,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    if (oldHash.isNotEmpty && oldHash != newHash) {
      unawaited(
        _db.collection('phoneLookup').doc(oldHash).delete().catchError((_) {}),
      );
    }
  }

  Future<void> _ensureGoogleSignInInitialized() {
    return _googleSignInInitFuture ??= GoogleSignIn.instance.initialize(
      serverClientId: _googleServerClientId,
    );
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    UserCredential? cred;
    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile')
        ..setCustomParameters({'prompt': 'select_account'});
      try {
        cred = await _auth.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        if (e.code == 'popup-blocked' ||
            e.code == 'operation-not-supported-in-this-environment') {
          await _auth.signInWithRedirect(provider);
          return null;
        }
        rethrow;
      }
    } else {
      await _ensureGoogleSignInInitialized();
      final GoogleSignInAccount account;
      try {
        account = await GoogleSignIn.instance.authenticate(
          scopeHint: const ['email', 'profile'],
        );
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled ||
            e.code == GoogleSignInExceptionCode.interrupted) {
          return null;
        }
        rethrow;
      }
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'missing-google-id-token',
          message: 'Google Sign-In did not return an ID token.',
        );
      }
      String? accessToken;
      try {
        final authz = await account.authorizationClient
            .authorizationForScopes(const ['email', 'profile']);
        accessToken = authz?.accessToken;
      } catch (_) {
        // idToken alone is sufficient for Firebase Auth GoogleAuthProvider.
      }
      cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(
          idToken: idToken,
          accessToken: accessToken,
        ),
      );
    }

    final fbUser = cred.user;
    if (fbUser == null) return null;
    return _syncFirebaseUserProfile(fbUser);
  }

  Future<AppUser> _syncFirebaseUserProfile(User fbUser) async {
    final uid = fbUser.uid;
    final docRef = _db.collection('users').doc(uid);
    final snap = await docRef.get();
    if (snap.exists && snap.data() != null) {
      final raw = snap.data()!;
      final parsed = parseUserDoc(uid, raw, fbUser: fbUser);
      final patch = <String, dynamic>{};
      if (raw['role'] == null) {
        patch['role'] = parsed.role == UserRole.admin ? 'admin' : 'instructor';
      }
      if (raw['firstName'] == null) patch['firstName'] = parsed.firstName;
      if (raw['lastName'] == null) patch['lastName'] = parsed.lastName;
      if (raw['active'] == null) patch['active'] = true;
      if ((raw['photoUrl'] == null || raw['photoUrl'] == '') &&
          parsed.photoUrl != null &&
          parsed.photoUrl!.isNotEmpty) {
        patch['photoUrl'] = parsed.photoUrl;
      }
      if (patch.isNotEmpty) {
        unawaited(docRef.set(patch, SetOptions(merge: true)).catchError((_) {}));
      }
      if (parsed.phone != null && parsed.phone!.trim().isNotEmpty) {
        unawaited(
          _syncPhoneLookup(
            uid: uid,
            email: parsed.email,
            newPhone: parsed.phone,
            authProvider: _resolveAuthProvider(fbUser),
          ).catchError((_) {}),
        );
      }
      _cached = parsed;
      return parsed;
    }

    final (firstName, lastName) = splitDisplayName(fbUser.displayName);
    final created = AppUser(
      uid: uid,
      role: UserRole.instructor,
      firstName: firstName,
      lastName: lastName,
      email: fbUser.email ?? '',
      photoUrl: fbUser.photoURL,
      active: false,
    );
    await docRef.set(created.toJson(), SetOptions(merge: true));
    _cached = created;
    return created;
  }

  @override
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) async {
    final normalizedPhone = FormValidators.normalizePhone(phone);
    final phoneHash = FormValidators.hashCanonicalPhone(normalizedPhone);
    if (phoneHash.isNotEmpty) {
      try {
        final existing = await _db
            .collection('phoneLookup')
            .doc(phoneHash)
            .get()
            .timeout(const Duration(seconds: 4));
        if (existing.exists) {
          throw const FormatException('PHONE_ALREADY_IN_USE');
        }
      } on FormatException {
        rethrow;
      } catch (e) {
        debugPrint('phoneLookup pre-check skipped: $e');
      }
    }

    _isRegistering = true;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = AppUser(
        uid: cred.user!.uid,
        role: UserRole.instructor,
        firstName: FormValidators.normalizeName(firstName),
        lastName: FormValidators.normalizeName(lastName),
        email: email.trim(),
        phone: normalizedPhone.isNotEmpty ? normalizedPhone : null,
        active: false,
      );
      await _db.collection('users').doc(user.uid).set(user.toJson());
      if (normalizedPhone.isNotEmpty) {
        try {
          await _syncPhoneLookup(
            uid: user.uid,
            email: user.email,
            newPhone: normalizedPhone,
            authProvider: 'password',
          ).timeout(const Duration(seconds: 5));
        } catch (e) {
          debugPrint('phoneLookup post-register sync skipped: $e');
        }
      }
      _cached = user;
      return user;
    } finally {
      _isRegistering = false;
    }
  }

  @override
  Future<String?> updateProfilePhoto({required Uint8List bytes}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final ref = _storage.ref('users/$uid/avatar.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    await _db.collection('users').doc(uid).set(
      {'photoUrl': url},
      SetOptions(merge: true),
    );
    if (_cached != null) {
      _cached = _cached!.copyWith(photoUrl: url);
    }
    return url;
  }

  @override
  Future<void> updateSelfProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    final fbUser = _auth.currentUser;
    final uid = fbUser?.uid;
    if (uid == null) return;
    final fn = FormValidators.normalizeName(firstName);
    final ln = FormValidators.normalizeName(lastName);
    final ph = phone == null ? '' : FormValidators.normalizePhone(phone);

    final existingSnap = await _db.collection('users').doc(uid).get();
    final oldPhone = existingSnap.data()?['phone'] as String?;
    final email = (existingSnap.data()?['email'] as String?) ??
        fbUser?.email ??
        _cached?.email ??
        '';
    if (email.isNotEmpty) {
      await _syncPhoneLookup(
        uid: uid,
        email: email,
        newPhone: ph.isNotEmpty ? ph : null,
        oldPhone: oldPhone,
        authProvider: _resolveAuthProvider(fbUser),
      );
    }

    await _db.collection('users').doc(uid).update({
      'firstName': fn,
      'lastName': ln,
      'phone': ph.isNotEmpty ? ph : null,
    });
    if (_cached != null) {
      _cached = _cached!.copyWith(
        firstName: fn,
        lastName: ln,
        phone: ph.isNotEmpty ? ph : null,
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb && _googleSignInInitFuture != null) {
      unawaited(GoogleSignIn.instance.signOut().catchError((_) {}));
    }
    _cached = null;
  }
}
