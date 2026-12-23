import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import 'firebase_doc_helpers.dart';

/// Handles expiring `campInvites/{code}` validation, direct enrollment,
/// and pending verification requests for [FirebaseCampRepository].
class FirebaseCampInviteService {
  final FirebaseFirestore _db;

  FirebaseCampInviteService(this._db);

  Future<({String code, String campId, String campName, bool autoApprove})>
      validateInviteCode(String joinCode) async {
    final code = joinCode.trim().toLowerCase();
    if (code.isEmpty) throw const FormatException('INVALID_CODE');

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
    if (campId.isEmpty) throw const FormatException('INVALID_CODE');
    return (
      code: code,
      campId: campId,
      campName: campName,
      autoApprove: autoApprove,
    );
  }

  Future<void> ensureInstructorParticipantDoc({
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
    } catch (_) {}
  }

  Future<Camp?> joinCampByCode({
    required String joinCode,
    required AppUser user,
  }) async {
    final valid = await validateInviteCode(joinCode);
    await _db.collection('users').doc(user.uid).update({
      'lastJoinCode': valid.code,
    });
    final campRef = _db.collection('camps').doc(valid.campId);
    await campRef.update({
      'instructorIds': FieldValue.arrayUnion([user.uid]),
    });
    await ensureInstructorParticipantDoc(campRef: campRef, user: user);

    final campDoc = await campRef.get();
    if (!campDoc.exists || campDoc.data() == null) return null;
    final camp = Camp.fromJson(normalizeFirestoreDoc(campDoc.id, campDoc.data()!));
    return camp.lifts.isEmpty ? camp.copyWith(lifts: kPoianaDefaultLifts) : camp;
  }

  Future<({String campId, String campName, bool autoApproved})>
      submitCampVerificationRequest({
    required String joinCode,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    if (user.blocked) throw const FormatException('ACCOUNT_BLOCKED');
    if (user.deactivated) throw const FormatException('ACCOUNT_DEACTIVATED');

    final valid = await validateInviteCode(joinCode);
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
      await ensureInstructorParticipantDoc(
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
}
