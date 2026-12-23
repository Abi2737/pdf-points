import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_lang.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';

/// Normalizes Firestore Timestamp values to ISO-8601 strings before Freezed JSON parsing
/// so domain models stay 100% Firebase-free (NAS/Docker portable).
Map<String, dynamic> _normalizeDoc(String id, Map<String, dynamic> raw) {
  final out = <String, dynamic>{'id': id};
  raw.forEach((key, value) {
    if (value is Timestamp) {
      out[key] = value.toDate().toUtc().toIso8601String();
    } else if (value is Map<String, dynamic>) {
      out[key] = _normalizeMap(value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

Map<String, dynamic> _normalizeMap(Map<String, dynamic> raw) {
  final out = <String, dynamic>{};
  raw.forEach((key, value) {
    if (value is Timestamp) {
      out[key] = value.toDate().toUtc().toIso8601String();
    } else if (value is Map<String, dynamic>) {
      out[key] = _normalizeMap(value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

class FirebaseAuthRepository implements AuthRepository {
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
  Future<AppUser> signInWithEmail({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    final fbUser = cred.user!;
    return _syncFirebaseUserProfile(fbUser);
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
    final providers = fbUser?.providerData.map((p) => p.providerId).toSet() ?? const {};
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

  @override
  Future<AppUser?> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile')
      ..setCustomParameters({'prompt': 'select_account'});

    UserCredential? cred;
    if (kIsWeb) {
      try {
        cred = await _auth.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        if (e.code == 'popup-blocked' ||
            e.code == 'operation-not-supported-in-this-environment') {
          // Mobile standalone PWAs sometimes block popups — gracefully fall back to redirect
          await _auth.signInWithRedirect(provider);
          return null;
        }
        rethrow;
      }
    } else {
      try {
        cred = await _auth.signInWithProvider(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'web-context-canceled' ||
            e.code == 'canceled' ||
            e.code == 'user-cancelled') {
          return null;
        }
        rethrow;
      }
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
      final parsed = _parseUserDoc(uid, raw, fbUser: fbUser);
      // Gently backfill missing v2 fields (e.g. role / firstName / photoUrl) on legacy v1 user docs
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

    final (firstName, lastName) = _splitDisplayName(
      fbUser.displayName,
      fbUser.email,
    );
    // New self-registered accounts start pending (`active: false`) until they enter a valid
    // non-expired camp invite code or are manually approved by an Admin.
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
        // Don't block account creation if phoneLookup rules aren't live yet or network hiccups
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

    // Check & sync phoneLookup before updating users/{uid} so duplicates are rejected atomically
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

    final updateData = <String, dynamic>{
      'firstName': fn,
      'lastName': ln,
      'phone': ph.isNotEmpty ? ph : null,
    };
    await _db.collection('users').doc(uid).update(updateData);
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
    _cached = null;
  }
}

/// Parses v2 `users/{uid}` docs including optional pending camp verification request fields.
AppUser _parseUserDoc(
  String uid,
  Map<String, dynamic> raw, {
  User? fbUser,
}) {
  final data = _normalizeMap(raw);
  final rawRole = data['role']?.toString().toLowerCase();
  final role = rawRole == 'admin'
      ? UserRole.admin
      : (rawRole == 'camp_manager'
          ? UserRole.campManager
          : UserRole.instructor);

  final email = (data['email'] as String?)?.trim().isNotEmpty == true
      ? (data['email'] as String).trim()
      : (fbUser?.email ?? '');

  String firstName = (data['firstName'] as String?)?.trim() ?? '';
  String lastName = (data['lastName'] as String?)?.trim() ?? '';
  if (firstName.isEmpty && lastName.isEmpty) {
    final legacyName = (data['username'] as String?)?.trim();
    final (fn, ln) = _splitDisplayName(
      (legacyName != null && legacyName.isNotEmpty)
          ? legacyName
          : fbUser?.displayName,
      email,
    );
    firstName = fn;
    lastName = ln;
  }

  final rawPhoto = (data['photoUrl'] as String?)?.trim() ??
      (data['image_url'] as String?)?.trim() ??
      fbUser?.photoURL;

  final reqCampId = (data['requestedCampId'] as String?)?.trim();
  final reqCampName = (data['requestedCampName'] as String?)?.trim();
  final reqJoinCode = (data['requestedJoinCode'] as String?)?.trim();
  final reqAt = (data['requestedAt'] as String?)?.trim();
  final rejCampName = (data['rejectedCampName'] as String?)?.trim();
  final rejAt = (data['rejectedAt'] as String?)?.trim();
  final deactAt = (data['deactivatedAt'] as String?)?.trim();
  final deactByUid = (data['deactivatedByUid'] as String?)?.trim();
  final deactByName = (data['deactivatedByName'] as String?)?.trim();

  return AppUser(
    uid: uid,
    role: role,
    firstName: firstName,
    lastName: lastName,
    email: email,
    phone: data['phone'] as String?,
    photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
    preferredLanguage: (data['preferredLanguage'] as String?) ?? 'ro',
    active: data['active'] is bool ? data['active'] as bool : true,
    blocked: data['blocked'] is bool ? data['blocked'] as bool : false,
    deactivated:
        data['deactivated'] is bool ? data['deactivated'] as bool : false,
    deactivatedAt: (deactAt != null && deactAt.isNotEmpty) ? deactAt : null,
    deactivatedByUid:
        (deactByUid != null && deactByUid.isNotEmpty) ? deactByUid : null,
    deactivatedByName:
        (deactByName != null && deactByName.isNotEmpty) ? deactByName : null,
    requestedCampId:
        (reqCampId != null && reqCampId.isNotEmpty) ? reqCampId : null,
    requestedCampName:
        (reqCampName != null && reqCampName.isNotEmpty) ? reqCampName : null,
    requestedJoinCode:
        (reqJoinCode != null && reqJoinCode.isNotEmpty) ? reqJoinCode : null,
    requestedAt: (reqAt != null && reqAt.isNotEmpty) ? reqAt : null,
    rejectedCampName:
        (rejCampName != null && rejCampName.isNotEmpty) ? rejCampName : null,
    rejectedAt: (rejAt != null && rejAt.isNotEmpty) ? rejAt : null,
  );
}

(String, String) _splitDisplayName(String? displayName, String? email) {
  final cleaned = FormValidators.normalizeName(displayName ?? '');
  if (cleaned.isNotEmpty) {
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return (parts.first, '');
    }
    return (parts.first, parts.sublist(1).join(' '));
  }
  return ('', '');
}

extension _UserDocStream on Stream<User?> {
  Stream<AppUser?> switchMapUser(
    FirebaseFirestore db,
    FirebaseAuth auth,
    void Function(AppUser?) onValue, {
    VoidCallback? onAccountDeleted,
    bool Function()? isRegistering,
  }) {
    final ctrl = StreamController<AppUser?>();
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? docSub;
    late final StreamSubscription<User?> authSub;

    authSub = listen((fbUser) {
      docSub?.cancel();
      if (fbUser == null) {
        onValue(null);
        ctrl.add(null);
        return;
      }
      bool hadExistingDoc = false;
      docSub = db.collection('users').doc(fbUser.uid).snapshots().listen(
        (snap) {
          if (snap.exists && snap.data() != null) {
            hadExistingDoc = true;
            final u = _parseUserDoc(fbUser.uid, snap.data()!, fbUser: fbUser);
            onValue(u);
            ctrl.add(u);
          } else if (hadExistingDoc) {
            // Document existed during this session and was deleted by an Admin/Camp Manager:
            // sign out cleanly without recreating the doc!
            onValue(null);
            ctrl.add(null);
            onAccountDeleted?.call();
            unawaited(auth.signOut().catchError((_) {}));
          } else if (isRegistering?.call() == true) {
            // registerInstructor() is actively writing users/{uid} with full Name & Phone;
            // wait for its snapshot instead of racing to write a blank fallback profile.
            return;
          } else {
            final (firstName, lastName) = _splitDisplayName(
              fbUser.displayName,
              fbUser.email,
            );
            final u = AppUser(
              uid: fbUser.uid,
              role: UserRole.instructor,
              firstName: firstName,
              lastName: lastName,
              email: fbUser.email ?? '',
              photoUrl: fbUser.photoURL,
              active: false,
            );
            // Auto-provision Firestore profile (pending activation) if signed in via Google redirect
            unawaited(
              db
                  .collection('users')
                  .doc(fbUser.uid)
                  .set(u.toJson(), SetOptions(merge: true))
                  .catchError((_) {}),
            );
            onValue(u);
            ctrl.add(u);
          }
        },
        onError: (Object err) {
          debugPrint('users/${fbUser.uid} snapshot error: $err');
        },
      );
    }, onError: ctrl.addError);

    ctrl.onCancel = () async {
      await docSub?.cancel();
      await authSub.cancel();
      await ctrl.close();
    };
    return ctrl.stream;
  }
}

/// Offline-first Firestore implementation of CampDataRepository.
class FirebaseCampRepository implements CampDataRepository {
  final FirebaseFirestore _db;
  static const _uuid = Uuid();

  FirebaseCampRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  @override
  bool get isDemoMode => false;

  @override
  Stream<List<Camp>> watchEnrolledCamps(String userUid, {bool isAdmin = false}) {
    Camp? parseCamp(QueryDocumentSnapshot<Map<String, dynamic>> d) {
      try {
        final camp = Camp.fromJson(_normalizeDoc(d.id, d.data()));
        return camp.lifts.isEmpty
            ? camp.copyWith(lifts: kPoianaDefaultLifts)
            : camp;
      } catch (_) {
        return null;
      }
    }

    if (isAdmin) {
      return _db.collection('camps').snapshots().map(
            (snap) => snap.docs.map(parseCamp).whereType<Camp>().toList(),
          );
    }

    // Merge camps where user is enrolled as instructor OR listed as camp manager
    final ctrl = StreamController<List<Camp>>();
    final byIdInstr = <String, Camp>{};
    final byIdMgr = <String, Camp>{};
    bool hasInstr = false;
    bool hasMgr = false;

    void emit() {
      if (ctrl.isClosed || (!hasInstr && !hasMgr)) return;
      final merged = <String, Camp>{...byIdInstr, ...byIdMgr};
      ctrl.add(merged.values.toList());
    }

    final subInstr = _db
        .collection('camps')
        .where('instructorIds', arrayContains: userUid)
        .snapshots()
        .listen((snap) {
      byIdInstr
        ..clear()
        ..addEntries(
          snap.docs
              .map(parseCamp)
              .whereType<Camp>()
              .map((c) => MapEntry(c.id, c)),
        );
      hasInstr = true;
      emit();
    }, onError: (_) {
      hasInstr = true;
      emit();
    });

    final subMgr = _db
        .collection('camps')
        .where('managerIds', arrayContains: userUid)
        .snapshots()
        .listen((snap) {
      byIdMgr
        ..clear()
        ..addEntries(
          snap.docs
              .map(parseCamp)
              .whereType<Camp>()
              .map((c) => MapEntry(c.id, c)),
        );
      hasMgr = true;
      emit();
    }, onError: (_) {
      hasMgr = true;
      emit();
    });

    ctrl.onCancel = () async {
      await subInstr.cancel();
      await subMgr.cancel();
      await ctrl.close();
    };
    return ctrl.stream;
  }

  Future<({String code, String campId, String campName, bool autoApprove})>
      _validateInviteCode(
    String joinCode,
  ) async {
    final code = joinCode.trim().toLowerCase();
    if (code.isEmpty) {
      throw const FormatException('INVALID_CODE');
    }

    final inviteSnap = await _db.collection('campInvites').doc(code).get();
    if (!inviteSnap.exists || inviteSnap.data() == null) {
      throw const FormatException('INVALID_CODE');
    }

    final invite = inviteSnap.data()!;
    if (invite['active'] == false) {
      throw const FormatException('EXPIRED_CODE');
    }

    DateTime? expiresAt;
    final rawExp = invite['expiresAt'];
    if (rawExp is Timestamp) {
      expiresAt = rawExp.toDate().toUtc();
    } else if (rawExp is String) {
      expiresAt = DateTime.tryParse(rawExp)?.toUtc();
    }
    if (expiresAt != null && expiresAt.isBefore(DateTime.now().toUtc())) {
      throw const FormatException('EXPIRED_CODE');
    }

    final campId = (invite['campId'] as String?)?.trim() ?? '';
    final campName = (invite['campName'] as String?)?.trim() ?? campId;
    final autoApprove = invite['autoApprove'] == true;
    if (campId.isEmpty) {
      throw const FormatException('INVALID_CODE');
    }
    return (
      code: code,
      campId: campId,
      campName: campName,
      autoApprove: autoApprove,
    );
  }

  Future<void> _ensureInstructorParticipantDoc({
    required DocumentReference<Map<String, dynamic>> campRef,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    try {
      final pRef = campRef.collection('participants').doc(user.uid);
      final pSnap = await pRef.get();
      if (pSnap.exists) return;
      final effectiveFirst =
          (firstName != null && firstName.trim().isNotEmpty)
              ? FormValidators.normalizeName(firstName)
              : user.firstName;
      final effectiveLast =
          (lastName != null && lastName.trim().isNotEmpty)
              ? FormValidators.normalizeName(lastName)
              : user.lastName;
      final normalizedPhone = phone != null
          ? FormValidators.normalizePhone(phone)
          : (user.phone ?? '');
      final instrParticipant = Participant(
        id: user.uid,
        sortOrder: 1050,
        firstName: effectiveFirst,
        lastName: effectiveLast,
        phone: normalizedPhone.isNotEmpty ? normalizedPhone : null,
        email: user.email,
        isInstructor: true,
        linkedUserId: user.uid,
      );
      await pRef.set(instrParticipant.toJson());
    } catch (_) {
      // Non-fatal if camp is locked or doc already managed
    }
  }

  @override
  Future<Camp?> joinCampByCode({required String joinCode, required AppUser user}) async {
    final valid = await _validateInviteCode(joinCode);

    // 1. Record verified invite code on active user doc (checked by firestore.rules; never modifies `active`)
    await _db.collection('users').doc(user.uid).update({
      'lastJoinCode': valid.code,
    });

    // 2. Enroll user in the target camp
    final campRef = _db.collection('camps').doc(valid.campId);
    await campRef.update({
      'instructorIds': FieldValue.arrayUnion([user.uid]),
    });

    await _ensureInstructorParticipantDoc(campRef: campRef, user: user);

    final campDoc = await campRef.get();
    if (!campDoc.exists || campDoc.data() == null) return null;
    final camp = Camp.fromJson(_normalizeDoc(campDoc.id, campDoc.data()!));
    return camp.lifts.isEmpty ? camp.copyWith(lifts: kPoianaDefaultLifts) : camp;
  }

  @override
  Future<({String campId, String campName, bool autoApproved})>
      submitCampVerificationRequest({
    required String joinCode,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    if (user.blocked) {
      throw const FormatException('ACCOUNT_BLOCKED');
    }
    if (user.deactivated) {
      throw const FormatException('ACCOUNT_DEACTIVATED');
    }
    final valid = await _validateInviteCode(joinCode);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final updateData = <String, dynamic>{};

    if (firstName != null && firstName.trim().isNotEmpty) {
      updateData['firstName'] = FormValidators.normalizeName(firstName);
    }
    if (lastName != null && lastName.trim().isNotEmpty) {
      updateData['lastName'] = FormValidators.normalizeName(lastName);
    }
    if (phone != null) {
      final ph = FormValidators.normalizePhone(phone);
      updateData['phone'] = ph.isNotEmpty ? ph : null;
      final newHash = FormValidators.hashCanonicalPhone(ph);
      final oldHash = FormValidators.hashCanonicalPhone(user.phone ?? '');
      if (newHash.isNotEmpty) {
        final lookupRef = _db.collection('phoneLookup').doc(newHash);
        final existing = await lookupRef.get();
        if (existing.exists && existing.data()?['uid'] != user.uid) {
          throw const FormatException('PHONE_ALREADY_IN_USE');
        }
        final providers = FirebaseAuth.instance.currentUser?.providerData
                .map((p) => p.providerId)
                .toSet() ??
            const {};
        final authProvider = providers.contains('password')
            ? 'password'
            : (providers.contains('google.com') ? 'google' : 'password');
        await lookupRef.set({
          'uid': user.uid,
          'email': user.email.trim(),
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

    if (valid.autoApprove) {
      // Direct Instructor Enrollment enabled on this camp: activate & enroll immediately
      updateData.addAll({
        'active': true,
        'blocked': false,
        'lastJoinCode': valid.code,
        'requestedCampId': FieldValue.delete(),
        'requestedCampName': FieldValue.delete(),
        'requestedJoinCode': FieldValue.delete(),
        'requestedAt': FieldValue.delete(),
        'rejectedCampName': FieldValue.delete(),
        'rejectedAt': FieldValue.delete(),
      });
      await _db.collection('users').doc(user.uid).update(updateData);

      final campRef = _db.collection('camps').doc(valid.campId);
      await campRef.update({
        'instructorIds': FieldValue.arrayUnion([user.uid]),
      });
      await _ensureInstructorParticipantDoc(
        campRef: campRef,
        user: user,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
      );
      return (campId: valid.campId, campName: valid.campName, autoApproved: true);
    }

    updateData.addAll({
      'requestedCampId': valid.campId,
      'requestedCampName': valid.campName,
      'requestedJoinCode': valid.code,
      'requestedAt': nowIso,
      'rejectedCampName': FieldValue.delete(),
      'rejectedAt': FieldValue.delete(),
    });
    await _db.collection('users').doc(user.uid).update(updateData);
    return (campId: valid.campId, campName: valid.campName, autoApproved: false);
  }

  @override
  Stream<List<AppUser>> watchPendingCampRequests() {
    return _db
        .collection('users')
        .where('active', isEqualTo: false)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => _parseUserDoc(d.id, d.data()))
          .where((u) => u.hasPendingCampRequest)
          .toList();
      list.sort((a, b) => (b.requestedAt ?? '').compareTo(a.requestedAt ?? ''));
      return list;
    });
  }

  @override
  Future<void> approvePendingUser({
    required AppUser pendingUser,
    required AppUser actor,
  }) async {
    final batch = _db.batch();
    final userRef = _db.collection('users').doc(pendingUser.uid);
    batch.update(userRef, {
      'active': true,
      'blocked': false,
      'deactivated': false,
      'deactivatedAt': FieldValue.delete(),
      'deactivatedByUid': FieldValue.delete(),
      'deactivatedByName': FieldValue.delete(),
      'requestedCampId': FieldValue.delete(),
      'requestedCampName': FieldValue.delete(),
      'requestedJoinCode': FieldValue.delete(),
      'requestedAt': FieldValue.delete(),
      'rejectedCampName': FieldValue.delete(),
      'rejectedAt': FieldValue.delete(),
    });

    final campId = pendingUser.requestedCampId?.trim();
    if (campId != null && campId.isNotEmpty) {
      final campRef = _db.collection('camps').doc(campId);
      batch.update(campRef, {
        'instructorIds': FieldValue.arrayUnion([pendingUser.uid]),
      });
      final instrParticipant = Participant(
        id: pendingUser.uid,
        sortOrder: 1050,
        firstName: pendingUser.firstName,
        lastName: pendingUser.lastName,
        phone: pendingUser.phone,
        email: pendingUser.email,
        isInstructor: true,
        linkedUserId: pendingUser.uid,
      );
      batch.set(
        campRef.collection('participants').doc(pendingUser.uid),
        instrParticipant.toJson(),
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  @override
  Future<void> rejectPendingUser({
    required String uid,
    required String campName,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _db.collection('users').doc(uid).update({
      'active': false,
      'blocked': false,
      'deactivated': false,
      'requestedCampId': FieldValue.delete(),
      'requestedCampName': FieldValue.delete(),
      'requestedJoinCode': FieldValue.delete(),
      'requestedAt': FieldValue.delete(),
      'rejectedCampName': campName,
      'rejectedAt': nowIso,
    });
  }

  @override
  Future<void> blockPendingUser({
    required String uid,
    String? phone,
  }) async {
    await _db.collection('users').doc(uid).update({
      'active': false,
      'blocked': true,
      'deactivated': false,
      'deactivatedAt': FieldValue.delete(),
      'deactivatedByUid': FieldValue.delete(),
      'deactivatedByName': FieldValue.delete(),
      'requestedCampId': FieldValue.delete(),
      'requestedCampName': FieldValue.delete(),
      'requestedJoinCode': FieldValue.delete(),
      'requestedAt': FieldValue.delete(),
      'rejectedCampName': FieldValue.delete(),
      'rejectedAt': FieldValue.delete(),
    });
    final phoneHash = FormValidators.hashCanonicalPhone(phone ?? '');
    if (phoneHash.isNotEmpty) {
      unawaited(
        _db.collection('phoneLookup').doc(phoneHash).delete().catchError((_) {}),
      );
    }
  }

  @override
  Future<void> unblockUser({required String uid}) async {
    await _db.collection('users').doc(uid).update({
      'blocked': false,
      'active': false,
      'deactivated': false,
      'deactivatedAt': FieldValue.delete(),
      'deactivatedByUid': FieldValue.delete(),
      'deactivatedByName': FieldValue.delete(),
      'requestedCampId': FieldValue.delete(),
      'requestedCampName': FieldValue.delete(),
      'requestedJoinCode': FieldValue.delete(),
      'requestedAt': FieldValue.delete(),
      'rejectedCampName': FieldValue.delete(),
      'rejectedAt': FieldValue.delete(),
    });
  }

  @override
  Future<void> deleteUserProfile({
    required String uid,
    String? phone,
  }) async {
    final phoneHash = FormValidators.hashCanonicalPhone(phone ?? '');
    if (phoneHash.isNotEmpty) {
      try {
        await _db.collection('phoneLookup').doc(phoneHash).delete();
      } catch (_) {}
    }
    await _db.collection('users').doc(uid).delete();
  }

  @override
  Stream<CampBundle?> watchCampBundle(String campId) {
    final campRef = _db.collection('camps').doc(campId);
    final ctrl = StreamController<CampBundle?>();

    Camp? camp;
    List<Participant> participants = const [];
    List<SkiGroup> groups = const [];
    List<LiftEvent> lifts = const [];
    List<SkiCard> cards = const [];
    List<CampAlert> alerts = const [];
    List<GroupTransferNotice> transferNotices = const [];
    List<LiveLocation> liveLocations = const [];
    List<GpxTrack> gpxTracks = const [];
    Map<String, ({int? points, String? verifiedDay})> globalLiftPoints = const {};

    void emit() {
      if (camp == null || ctrl.isClosed) return;
      final effectiveLifts = camp!.lifts.map((l) {
        final ov = globalLiftPoints[l.id];
        if (ov == null) return l;
        return l.copyWith(
          defaultPoints: ov.points ?? l.defaultPoints,
          verifiedDay: ov.verifiedDay ?? l.verifiedDay,
        );
      }).toList();
      ctrl.add(CampBundle(
        camp: camp!.copyWith(lifts: effectiveLifts),
        participants: participants,
        groups: groups,
        liftEvents: lifts,
        cards: cards,
        alerts: alerts,
        transferNotices: transferNotices,
        liveLocations: liveLocations,
        gpxTracks: gpxTracks,
      ));
    }

    final subs = <StreamSubscription<dynamic>>[
      campRef.snapshots().listen((snap) {
        if (!snap.exists || snap.data() == null) {
          ctrl.add(null);
          return;
        }
        final parsed = Camp.fromJson(_normalizeDoc(snap.id, snap.data()!));
        camp = parsed.lifts.isEmpty ? parsed.copyWith(lifts: kPoianaDefaultLifts) : parsed;
        emit();
      }),
      campRef.collection('participants').snapshots().listen((snap) {
        participants = snap.docs
            .map((d) => Participant.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        emit();
      }),
      campRef.collection('groups').snapshots().listen((snap) {
        groups = snap.docs
            .map((d) => SkiGroup.fromJson(_normalizeDoc(d.id, d.data())))
            .toList();
        emit();
      }),
      campRef.collection('liftEvents').snapshots().listen((snap) {
        lifts = snap.docs
            .map((d) => LiftEvent.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        emit();
      }),
      campRef.collection('cards').snapshots().listen((snap) {
        cards = snap.docs
            .map((d) => SkiCard.fromJson(_normalizeDoc(d.id, d.data())))
            .toList();
        emit();
      }),
      campRef.collection('alerts').snapshots().listen((snap) {
        alerts = snap.docs
            .map((d) => CampAlert.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        emit();
      }),
      campRef.collection('groupTransfers').snapshots().listen((snap) {
        transferNotices = snap.docs
            .map((d) => GroupTransferNotice.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        emit();
      }),
      campRef.collection('liveLocations').snapshots().listen((snap) {
        liveLocations = snap.docs.map((d) {
          final m = _normalizeDoc(d.id, d.data());
          m['instructorUid'] ??= d.id;
          return LiveLocation.fromJson(m);
        }).toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        emit();
      }),
      campRef.collection('gpxTracks').snapshots().listen((snap) {
        gpxTracks = snap.docs
            .map((d) => GpxTrack.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
        emit();
      }),
      _db.collection('lift-points').snapshots().listen((snap) {
        final next = <String, ({int? points, String? verifiedDay})>{};
        for (final d in snap.docs) {
          final data = d.data();
          final pts = data['points'] ?? data['defaultPoints'];
          final vDay = data['verifiedDay'] as String?;
          next[d.id] = (
            points: (pts is num && pts.toInt() > 0) ? pts.toInt() : null,
            verifiedDay: vDay,
          );
        }
        globalLiftPoints = next;
        emit();
      }),
    ];

    ctrl.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
      await ctrl.close();
    };

    return ctrl.stream;
  }

  @override
  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
    String? phone,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final participantRef = campRef.collection('participants').doc(participantId);
    final now = DateTime.now().toUtc().toIso8601String();

    String? oldGroupId;
    String? oldGroupName;
    String? oldPhone;
    String? oldInstructorUid;
    String participantName = participantId;

    try {
      final pSnap = await participantRef.get();
      if (pSnap.exists && pSnap.data() != null) {
        final p = Participant.fromJson(_normalizeDoc(pSnap.id, pSnap.data()!));
        oldGroupId = p.currentGroupId;
        oldGroupName = p.currentGroupName;
        oldPhone = p.phone;
        participantName = p.fullName;
        if (oldGroupId != null && oldGroupId != groupId) {
          final gSnap = await campRef.collection('groups').doc(oldGroupId).get();
          if (gSnap.exists && gSnap.data() != null) {
            oldInstructorUid = gSnap.data()!['instructorUid'] as String?;
          }
        }
      }
    } catch (_) {}

    final batch = _db.batch();
    final updateData = <String, dynamic>{
      'currentGroupId': groupId,
      'currentGroupName': groupName,
    };
    if (phone != null && phone.trim().isNotEmpty) {
      updateData['phone'] = phone.trim();
    }
    batch.update(participantRef, updateData);

    if (oldGroupId != null && oldGroupId != groupId) {
      final noticeId = 'tr-${_uuid.v4().substring(0, 8)}';
      final notice = GroupTransferNotice(
        id: noticeId,
        participantId: participantId,
        participantName: participantName,
        fromGroupId: oldGroupId,
        fromGroupName: oldGroupName,
        fromInstructorUid: oldInstructorUid,
        toGroupId: groupId,
        toGroupName: groupName,
        movedByUid: actorUid,
        movedByName: actorName,
        createdAt: now,
      );
      batch.set(campRef.collection('groupTransfers').doc(noticeId), notice.toJson());
    }

    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'PARTICIPANT_ASSIGNED',
      'entityType': 'participant',
      'entityId': participantId,
      'before': {
        'currentGroupId': oldGroupId,
        'currentGroupName': oldGroupName,
        'phone': oldPhone,
      },
      'after': {
        'currentGroupId': groupId,
        'currentGroupName': groupName,
        'phone': updateData['phone'] ?? oldPhone,
      },
      'timestamp': now,
    });

    await batch.commit();
  }

  @override
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final participantRef = campRef.collection('participants').doc(participantId);
    final now = DateTime.now().toUtc().toIso8601String();

    String? oldGroupId;
    String? oldGroupName;
    try {
      final pSnap = await participantRef.get();
      if (pSnap.exists && pSnap.data() != null) {
        oldGroupId = pSnap.data()!['currentGroupId'] as String?;
        oldGroupName = pSnap.data()!['currentGroupName'] as String?;
      }
    } catch (_) {}

    final batch = _db.batch();
    batch.update(participantRef, {
      'currentGroupId': null,
      'currentGroupName': null,
    });
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'PARTICIPANT_REMOVED_FROM_GROUP',
      'entityType': 'participant',
      'entityId': participantId,
      'before': {
        'currentGroupId': oldGroupId,
        'currentGroupName': oldGroupName,
      },
      'after': {
        'currentGroupId': null,
        'currentGroupName': null,
      },
      'timestamp': now,
    });
    await batch.commit();
  }

  @override
  Future<void> acknowledgeTransferNotice({
    required String campId,
    required String noticeId,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('groupTransfers')
        .doc(noticeId)
        .update({
      'acknowledged': true,
      'acknowledgedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<SkiGroup> createSkiGroup({
    required String campId,
    required String name,
    required String instructorUid,
    required String instructorName,
    Uint8List? photoBytes,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final groupId = 'grp-${_uuid.v4().substring(0, 8)}';
    final now = DateTime.now().toUtc().toIso8601String();
    String? photoUrl;
    if (photoBytes != null) {
      final storageRef =
          FirebaseStorage.instance.ref('camps/$campId/groups/$groupId/cover.jpg');
      await storageRef.putData(photoBytes, SettableMetadata(contentType: 'image/jpeg'));
      photoUrl = await storageRef.getDownloadURL();
    }
    final group = SkiGroup(
      id: groupId,
      name: name.trim(),
      instructorUid: instructorUid,
      instructorName: instructorName,
      photoUrl: photoUrl,
      createdAt: now,
    );
    final batch = _db.batch();
    batch.set(campRef.collection('groups').doc(groupId), group.toJson());
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': instructorUid,
      'actorName': instructorName,
      'actorRole': 'instructor',
      'action': 'GROUP_CREATED',
      'entityType': 'group',
      'entityId': groupId,
      'after': {'name': group.name},
      'timestamp': now,
    });
    await batch.commit();
    return group;
  }

  @override
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) async {
    final storageRef =
        FirebaseStorage.instance.ref('camps/$campId/groups/$groupId/cover.jpg');
    await storageRef.putData(photoBytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await storageRef.getDownloadURL();
    await _db
        .collection('camps')
        .doc(campId)
        .collection('groups')
        .doc(groupId)
        .update({'photoUrl': url});
    return url;
  }

  @override
  Future<Participant> addParticipantByInstructor({
    required String campId,
    required String firstName,
    required String lastName,
    String? phone,
    String? comment,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final pid = 'p-inst-${_uuid.v4().substring(0, 8)}';
    final now = DateTime.now().toUtc().toIso8601String();
    final participant = Participant(
      id: pid,
      sortOrder: 900,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      phone: phone?.trim().isNotEmpty == true ? phone!.trim() : null,
      comment: comment?.trim().isNotEmpty == true ? comment!.trim() : null,
      currentGroupId: groupId,
      currentGroupName: groupName,
      addedByInstructor: true,
      createdByUid: actorUid,
    );
    final batch = _db.batch();
    batch.set(campRef.collection('participants').doc(pid), participant.toJson());
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'PARTICIPANT_ADDED',
      'entityType': 'participant',
      'entityId': pid,
      'after': {
        'fullName': participant.fullName,
        'phone': participant.phone,
        'comment': participant.comment,
        'currentGroupId': groupId,
        'currentGroupName': groupName,
      },
      'timestamp': now,
    });
    await batch.commit();
    return participant;
  }

  @override
  Future<void> updateParticipantDetails({
    required String campId,
    required String participantId,
    String? phone,
    String? comment,
    String? actorUid,
    String? actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final participantRef = campRef.collection('participants').doc(participantId);
    final newPhone = phone?.trim().isNotEmpty == true ? phone!.trim() : null;
    final newComment =
        comment?.trim().isNotEmpty == true ? comment!.trim() : null;

    String? oldPhone;
    String? oldComment;
    if (actorUid != null && actorUid.isNotEmpty) {
      try {
        final pSnap = await participantRef.get();
        if (pSnap.exists && pSnap.data() != null) {
          oldPhone = pSnap.data()!['phone'] as String?;
          oldComment = pSnap.data()!['comment'] as String?;
        }
      } catch (_) {}
    }

    final batch = _db.batch();
    batch.update(participantRef, {
      'phone': newPhone,
      'comment': newComment,
    });
    if (actorUid != null && actorUid.isNotEmpty) {
      final logId = 'aud-${_uuid.v4().substring(0, 8)}';
      batch.set(campRef.collection('auditLogs').doc(logId), {
        'id': logId,
        'actorUid': actorUid,
        'actorName': actorName ?? actorUid,
        'actorRole': 'instructor',
        'action': 'PARTICIPANT_DETAILS_UPDATED',
        'entityType': 'participant',
        'entityId': participantId,
        'before': {
          'phone': oldPhone,
          'comment': oldComment,
        },
        'after': {
          'phone': newPhone,
          'comment': newComment,
        },
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
    required String actorName,
  }) async {
    final batch = _db.batch();
    final campRef = _db.collection('camps').doc(campId);
    for (final ev in events) {
      batch.set(campRef.collection('liftEvents').doc(ev.id), ev.toJson());
    }
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': events.isNotEmpty ? events.first.recordedByUid : 'instructor',
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'LIFTS_ADDED',
      'entityType': 'liftEvent',
      'entityId': events.isNotEmpty ? events.first.id : 'batch',
      'after': {'count': events.length, 'lift': events.isNotEmpty ? events.first.liftName : null},
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
    await batch.commit();
  }

  @override
  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final now = DateTime.now().toUtc().toIso8601String();
    await campRef.collection('liftEvents').doc(eventId).update({
      'deleted': true,
      'updatedAt': now,
      'updatedByUid': actorUid,
    });
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    await campRef.collection('auditLogs').doc(logId).set({
      'id': logId,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'LIFT_DELETED',
      'entityType': 'liftEvent',
      'entityId': eventId,
      'timestamp': now,
    });
  }

  @override
  Future<void> addAlert({required String campId, required CampAlert alert}) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('alerts')
        .doc(alert.id)
        .set(alert.toJson());
  }

  @override
  Future<void> resolveAlert({required String campId, required String alertId}) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('alerts')
        .doc(alertId)
        .update({
      'status': 'resolved',
      'resolvedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
  }) async {
    final now = DateTime.now().toUtc();
    final todayIso = now.toIso8601String().substring(0, 10);
    final def = kPoianaDefaultLifts.where((l) => l.id == liftId).firstOrNull;
    await _db.collection('lift-points').doc(liftId).set(
      {
        'id': liftId,
        if (def != null) 'name': def.name,
        if (def != null) 'code': def.code,
        if (def != null) 'type': def.type.name,
        if (def != null) 'locationName': def.locationName,
        'points': newPoints,
        'defaultPoints': newPoints,
        'verifiedDay': todayIso,
        'updatedByUid': actorUid,
        'updatedByName': actorName,
        'updatedAt': now.toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> upsertLiveLocation({
    required String campId,
    required LiveLocation location,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('liveLocations')
        .doc(location.instructorUid)
        .set(location.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  }) async {
    final storageRef = FirebaseStorage.instance.ref(track.storagePath);
    await storageRef.putString(
      gpxXmlContent,
      metadata: SettableMetadata(contentType: 'application/gpx+xml'),
    );
    await _db
        .collection('camps')
        .doc(campId)
        .collection('gpxTracks')
        .doc(track.id)
        .set(track.toJson());
  }

  @override
  Future<Camp> importExcelCamp({
    required ParsedExcelCamp parsed,
    required AppUser adminUser,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final joinCode = parsed.camp.joinCode.trim().toLowerCase();
    final camp = parsed.camp.copyWith(
      joinCode: joinCode,
      instructorIds: [adminUser.uid],
      managerIds: [adminUser.uid],
    );

    final campRef = _db.collection('camps').doc(camp.id);
    final inviteRef = _db.collection('campInvites').doc(joinCode);

    final ops = <void Function(WriteBatch)>[
      (b) => b.set(campRef, camp.toJson()),
      (b) => b.set(inviteRef, {
            'code': joinCode,
            'campId': camp.id,
            'campName': camp.name,
            'active': true,
            'autoApprove': camp.allowDirectInstructorJoin,
            'expiresAt': Timestamp.fromDate(parsed.inviteExpiresAt.toUtc()),
            'createdByUid': adminUser.uid,
            'createdAt': nowIso,
          }),
    ];

    // Ensure the importing Admin/Manager is also present as an instructor participant so My Group works immediately
    bool adminIncluded = false;
    for (final p in parsed.participants) {
      if (p.isInstructor &&
          (p.linkedUserId == adminUser.uid || p.id == adminUser.uid)) {
        adminIncluded = true;
      }
      ops.add(
        (b) => b.set(campRef.collection('participants').doc(p.id), p.toJson()),
      );
    }
    if (!adminIncluded) {
      final adminParticipant = Participant(
        id: adminUser.uid,
        sortOrder: 1099,
        firstName: adminUser.firstName,
        lastName: adminUser.lastName,
        phone: adminUser.phone,
        email: adminUser.email,
        isInstructor: true,
        linkedUserId: adminUser.uid,
      );
      ops.add(
        (b) => b.set(
          campRef.collection('participants').doc(adminParticipant.id),
          adminParticipant.toJson(),
        ),
      );
    }

    for (final c in parsed.cards) {
      ops.add((b) => b.set(campRef.collection('cards').doc(c.id), c.toJson()));
    }

    for (final e in parsed.liftEvents) {
      ops.add(
        (b) => b.set(campRef.collection('liftEvents').doc(e.id), e.toJson()),
      );
    }

    // Commit in chunks of 400 to stay safely below Firestore's 500-op WriteBatch limit
    const chunkSize = 400;
    for (int i = 0; i < ops.length; i += chunkSize) {
      final end = (i + chunkSize < ops.length) ? i + chunkSize : ops.length;
      final batch = _db.batch();
      for (int j = i; j < end; j++) {
        ops[j](batch);
      }
      await batch.commit();
    }

    return camp;
  }

  @override
  Future<Camp> createManualCamp({
    required Camp camp,
    required DateTime inviteExpiresAt,
    required AppUser creator,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final joinCode = camp.joinCode.trim().toLowerCase();
    final finalCamp = camp.copyWith(
      joinCode: joinCode,
      lifts: camp.lifts.isEmpty ? kPoianaDefaultLifts : camp.lifts,
      instructorIds: {...camp.instructorIds, creator.uid}.toList(),
      managerIds: {...camp.managerIds, creator.uid}.toList(),
    );

    final campRef = _db.collection('camps').doc(finalCamp.id);
    final batch = _db.batch();
    batch.set(campRef, finalCamp.toJson());
    if (joinCode.isNotEmpty) {
      batch.set(_db.collection('campInvites').doc(joinCode), {
        'code': joinCode,
        'campId': finalCamp.id,
        'campName': finalCamp.name,
        'active': finalCamp.status == CampStatus.active,
        'autoApprove': finalCamp.allowDirectInstructorJoin,
        'expiresAt': Timestamp.fromDate(inviteExpiresAt.toUtc()),
        'createdByUid': creator.uid,
        'createdAt': nowIso,
      });
    }
    final creatorParticipant = Participant(
      id: creator.uid,
      sortOrder: 1001,
      firstName: creator.firstName,
      lastName: creator.lastName,
      phone: creator.phone,
      email: creator.email,
      isInstructor: true,
      linkedUserId: creator.uid,
    );
    batch.set(
      campRef.collection('participants').doc(creatorParticipant.id),
      creatorParticipant.toJson(),
    );
    await batch.commit();
    return finalCamp;
  }

  @override
  Future<DateTime?> getCampInviteExpiry(String joinCode) async {
    final code = joinCode.trim().toLowerCase();
    if (code.isEmpty) return null;
    try {
      final snap = await _db.collection('campInvites').doc(code).get();
      if (!snap.exists || snap.data() == null) return null;
      final raw = snap.data()!['expiresAt'];
      if (raw is Timestamp) return raw.toDate().toUtc();
      if (raw is String) return DateTime.tryParse(raw)?.toUtc();
    } catch (_) {}
    return null;
  }

  @override
  Future<void> updateCamp({
    required Camp updatedCamp,
    String? previousJoinCode,
    DateTime? inviteExpiresAt,
    required AppUser adminUser,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final newCode = FormValidators.normalizeCampInviteCode(updatedCamp.joinCode);
    final oldCode = previousJoinCode == null
        ? null
        : FormValidators.normalizeCampInviteCode(previousJoinCode);
    if (newCode.isNotEmpty) {
      final codeErr = FormValidators.validateCampInviteCode(
        newCode,
        l10n: AppLangX.fromCode(adminUser.preferredLanguage).l10n,
      );
      if (codeErr != null) {
        throw FormatException(codeErr);
      }
    }
    final campToSave = updatedCamp.copyWith(joinCode: newCode);

    // Default invite expiration if not explicitly provided: last ski day + 1 day
    DateTime effectiveExpiry =
        inviteExpiresAt?.toUtc() ?? DateTime.now().toUtc().add(const Duration(days: 14));
    if (inviteExpiresAt == null && campToSave.skiDays.isNotEmpty) {
      final sorted = [...campToSave.skiDays]..sort();
      final lastDt = DateTime.tryParse('${sorted.last}T23:59:59Z');
      if (lastDt != null) {
        effectiveExpiry = lastDt.add(const Duration(days: 1));
      }
    }

    final batch = _db.batch();
    batch.set(
      _db.collection('camps').doc(campToSave.id),
      campToSave.toJson(),
      SetOptions(merge: true),
    );

    if (newCode.isNotEmpty) {
      batch.set(
        _db.collection('campInvites').doc(newCode),
        {
          'code': newCode,
          'campId': campToSave.id,
          'campName': campToSave.name,
          'active': campToSave.status == CampStatus.active,
          'autoApprove': campToSave.allowDirectInstructorJoin,
          'expiresAt': Timestamp.fromDate(effectiveExpiry),
          'updatedByUid': adminUser.uid,
          'updatedAt': nowIso,
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();

    // Clean up old invite doc separately (best-effort) so a missing/legacy doc
    // or non-admin delete rule can never roll back the camp + new invite write.
    if (oldCode != null &&
        oldCode.isNotEmpty &&
        oldCode != newCode &&
        !oldCode.contains('/')) {
      try {
        await _db.collection('campInvites').doc(oldCode).delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> deleteCamp({
    required String campId,
    String? joinCode,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    const subcollections = [
      'participants',
      'groups',
      'liftEvents',
      'cards',
      'alerts',
      'groupTransfers',
      'liveLocations',
      'gpxTracks',
      'payments',
      'cardTransactions',
      'expenses',
      'auditLogs',
    ];

    final deleteRefs = <DocumentReference<Map<String, dynamic>>>[];
    for (final sub in subcollections) {
      try {
        final snap = await campRef.collection(sub).get();
        for (final doc in snap.docs) {
          deleteRefs.add(doc.reference);
        }
      } catch (_) {}
    }

    final code = joinCode?.trim().toLowerCase();
    if (code != null && code.isNotEmpty) {
      deleteRefs.add(_db.collection('campInvites').doc(code));
    }
    deleteRefs.add(campRef);

    const chunkSize = 400;
    for (int i = 0; i < deleteRefs.length; i += chunkSize) {
      final end = (i + chunkSize < deleteRefs.length)
          ? i + chunkSize
          : deleteRefs.length;
      final batch = _db.batch();
      for (int j = i; j < end; j++) {
        batch.delete(deleteRefs[j]);
      }
      await batch.commit();
    }
  }

  @override
  Future<List<AppUser>> listAllUsers() async {
    final snap = await _db.collection('users').get();
    final users = snap.docs
        .map((d) => _parseUserDoc(d.id, d.data()))
        // Hide unverified accounts that never entered a valid camp invite code (handled in Web Admin only),
        // while keeping active, pending-with-code, deactivated, and blocked accounts.
        .where(
          (u) => u.active || u.hasPendingCampRequest || u.isDeactivated || u.blocked,
        )
        .toList();
    users.sort((a, b) {
      int groupRank(AppUser u) {
        if (u.hasPendingCampRequest) return 0;
        if (u.active && !u.blocked && !u.deactivated) return 1;
        if (u.isDeactivated) return 2;
        return 3; // blocked
      }

      final gr = groupRank(a).compareTo(groupRank(b));
      if (gr != 0) return gr;
      int roleRank(UserRole r) => switch (r) {
            UserRole.admin => 0,
            UserRole.campManager => 1,
            UserRole.instructor => 2,
          };
      final rr = roleRank(a.role).compareTo(roleRank(b.role));
      if (rr != 0) return rr;
      return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
    });
    return users;
  }

  @override
  Stream<Map<String, AppUser>> watchUserProfiles() {
    return _db.collection('users').snapshots().map((snap) {
      return {
        for (final d in snap.docs) d.id: _parseUserDoc(d.id, d.data()),
      };
    });
  }

  @override
  Future<void> setUserActiveStatus({
    required String uid,
    required bool active,
    AppUser? actor,
  }) async {
    if (active) {
      await _db.collection('users').doc(uid).update({
        'active': true,
        'blocked': false,
        'deactivated': false,
        'deactivatedAt': FieldValue.delete(),
        'deactivatedByUid': FieldValue.delete(),
        'deactivatedByName': FieldValue.delete(),
      });
    } else {
      await _db.collection('users').doc(uid).update({
        'active': false,
        'deactivated': true,
        'deactivatedAt': DateTime.now().toUtc().toIso8601String(),
        if (actor != null) 'deactivatedByUid': actor.uid,
        if (actor != null) 'deactivatedByName': actor.fullName,
      });
    }
  }

  @override
  Future<void> setUserRole({
    required String uid,
    required UserRole role,
  }) async {
    final raw = switch (role) {
      UserRole.admin => 'admin',
      UserRole.campManager => 'camp_manager',
      UserRole.instructor => 'instructor',
    };
    await _db.collection('users').doc(uid).update({'role': raw});
  }

  @override
  Future<void> resetDemoData() async {
    // No-op in Firebase mode
  }
}
