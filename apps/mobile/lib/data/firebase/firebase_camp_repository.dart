import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_lang.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'firebase_camp_invite_service.dart';
import 'firebase_doc_helpers.dart';

class FirebaseCampRepository implements CampRepository {
  final FirebaseFirestore _db;
  final FirebaseCampInviteService _invites;

  FirebaseCampRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance,
        _invites = FirebaseCampInviteService(db ?? FirebaseFirestore.instance);

  @override
  bool get isDemoMode => false;

  Camp? _parseCampDoc(String id, Map<String, dynamic> data) {
    try {
      final camp = Camp.fromJson(normalizeFirestoreDoc(id, data));
      return camp.lifts.isEmpty
          ? camp.copyWith(lifts: kPoianaDefaultLifts)
          : camp;
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<Camp?> watchCamp(String campId) {
    return _db.collection('camps').doc(campId).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return _parseCampDoc(snap.id, snap.data()!);
    });
  }

  @override
  Stream<List<Camp>> watchEnrolledCamps(String userUid, {bool isAdmin = false}) {
    if (isAdmin) {
      return _db.collection('camps').snapshots().map(
            (snap) => snap.docs
                .map((d) => _parseCampDoc(d.id, d.data()))
                .whereType<Camp>()
                .toList(),
          );
    }

    final ctrl = StreamController<List<Camp>>();
    final byIdInstr = <String, Camp>{};
    final byIdMgr = <String, Camp>{};
    bool hasInstr = false;
    bool hasMgr = false;

    void emit() {
      if (ctrl.isClosed || (!hasInstr && !hasMgr)) return;
      ctrl.add(<String, Camp>{...byIdInstr, ...byIdMgr}.values.toList());
    }

    final subInstr = _db
        .collection('camps')
        .where('instructorIds', arrayContains: userUid)
        .snapshots()
        .listen(
      (snap) {
        byIdInstr
          ..clear()
          ..addEntries(
            snap.docs
                .map((d) => _parseCampDoc(d.id, d.data()))
                .whereType<Camp>()
                .map((c) => MapEntry(c.id, c)),
          );
        hasInstr = true;
        emit();
      },
      onError: (_) {
        hasInstr = true;
        emit();
      },
    );

    final subMgr = _db
        .collection('camps')
        .where('managerIds', arrayContains: userUid)
        .snapshots()
        .listen(
      (snap) {
        byIdMgr
          ..clear()
          ..addEntries(
            snap.docs
                .map((d) => _parseCampDoc(d.id, d.data()))
                .whereType<Camp>()
                .map((c) => MapEntry(c.id, c)),
          );
        hasMgr = true;
        emit();
      },
      onError: (_) {
        hasMgr = true;
        emit();
      },
    );

    ctrl.onCancel = () async {
      await subInstr.cancel();
      await subMgr.cancel();
      await ctrl.close();
    };
    return ctrl.stream;
  }

  @override
  Future<Camp?> joinCampByCode({
    required String joinCode,
    required AppUser user,
  }) =>
      _invites.joinCampByCode(joinCode: joinCode, user: user);

  @override
  Future<({String campId, String campName, bool autoApproved})>
      submitCampVerificationRequest({
    required String joinCode,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  }) =>
      _invites.submitCampVerificationRequest(
        joinCode: joinCode,
        user: user,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
      );

  @override
  Future<DateTime?> getCampInviteExpiry(String joinCode) =>
      _invites.getCampInviteExpiry(joinCode);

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
    final ops = <void Function(WriteBatch)>[
      (b) => b.set(campRef, camp.toJson()),
      (b) => b.set(_db.collection('campInvites').doc(joinCode), {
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
      if (codeErr != null) throw FormatException(codeErr);
    }
    final campToSave = updatedCamp.copyWith(joinCode: newCode);

    DateTime effectiveExpiry = inviteExpiresAt?.toUtc() ??
        DateTime.now().toUtc().add(const Duration(days: 14));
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
  Future<void> deleteCamp({required String campId, String? joinCode}) async {
    final campRef = _db.collection('camps').doc(campId);
    const subcollections = [
      'participants', 'groups', 'liftEvents', 'cards', 'alerts',
      'groupTransfers', 'liveLocations', 'gpxTracks', 'payments',
      'cardTransactions', 'expenses', 'auditLogs',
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
  Future<void> resetDemoData() async {}
}
