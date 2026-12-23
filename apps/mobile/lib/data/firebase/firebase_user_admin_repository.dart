import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/user_admin_repository.dart';
import 'firebase_doc_helpers.dart';

class FirebaseUserAdminRepository implements UserAdminRepository {
  final FirebaseFirestore _db;

  FirebaseUserAdminRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  @override
  Stream<List<AppUser>> watchPendingCampRequests() {
    return _db
        .collection('users')
        .where('active', isEqualTo: false)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => parseUserDoc(d.id, d.data()))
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
  Future<List<AppUser>> listAllUsers() async {
    final snap = await _db.collection('users').get();
    final users = snap.docs
        .map((d) => parseUserDoc(d.id, d.data()))
        .where(
          (u) =>
              u.active || u.hasPendingCampRequest || u.isDeactivated || u.blocked,
        )
        .toList();
    users.sort((a, b) {
      int groupRank(AppUser u) {
        if (u.hasPendingCampRequest) return 0;
        if (u.active && !u.blocked && !u.deactivated) return 1;
        if (u.isDeactivated) return 2;
        return 3;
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
    return _db.collection('users').snapshots().map(
          (snap) => {
            for (final d in snap.docs) d.id: parseUserDoc(d.id, d.data()),
          },
        );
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
}
