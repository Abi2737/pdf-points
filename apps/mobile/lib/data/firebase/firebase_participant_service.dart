import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/camp_models.dart';
import '../../domain/models/tracking_models.dart';
import 'firebase_doc_helpers.dart';
import 'firebase_lift_service.dart';

/// Handles Firestore participant stream & slope-side participant mutations.
class FirebaseParticipantService {
  final FirebaseFirestore _db;
  final FirebaseLiftService _audit;
  static const _uuid = Uuid();

  FirebaseParticipantService(this._db, this._audit);

  Stream<List<Participant>> watchParticipants(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('participants')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(
            (d) => Participant.fromJson(normalizeFirestoreDoc(d.id, d.data())),
          )
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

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
      createdByName: actorName.trim().isNotEmpty ? actorName.trim() : null,
    );
    final batch = _db.batch();
    batch.set(campRef.collection('participants').doc(pid), participant.toJson());
    _audit.addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'PARTICIPANT_ADDED',
      entityType: 'participant',
      entityId: pid,
      after: {
        'fullName': participant.fullName,
        'phone': participant.phone,
        'comment': participant.comment,
        'currentGroupId': groupId,
        'currentGroupName': groupName,
      },
      timestamp: now,
    );
    await batch.commit();
    return participant;
  }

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
    batch.update(participantRef, {'phone': newPhone, 'comment': newComment});
    if (actorUid != null && actorUid.isNotEmpty) {
      _audit.addAudit(
        batch,
        campRef,
        actorUid: actorUid,
        actorName: actorName ?? actorUid,
        action: 'PARTICIPANT_DETAILS_UPDATED',
        entityType: 'participant',
        entityId: participantId,
        before: {'phone': oldPhone, 'comment': oldComment},
        after: {'phone': newPhone, 'comment': newComment},
        timestamp: DateTime.now().toUtc().toIso8601String(),
      );
    }
    await batch.commit();
  }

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
        final p =
            Participant.fromJson(normalizeFirestoreDoc(pSnap.id, pSnap.data()!));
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
      batch.set(
        campRef.collection('groupTransfers').doc(noticeId),
        notice.toJson(),
      );
    }

    _audit.addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'PARTICIPANT_ASSIGNED',
      entityType: 'participant',
      entityId: participantId,
      before: {
        'currentGroupId': oldGroupId,
        'currentGroupName': oldGroupName,
        'phone': oldPhone,
      },
      after: {
        'currentGroupId': groupId,
        'currentGroupName': groupName,
        'phone': updateData['phone'] ?? oldPhone,
      },
      timestamp: now,
    );
    await batch.commit();
  }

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
    _audit.addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'PARTICIPANT_REMOVED_FROM_GROUP',
      entityType: 'participant',
      entityId: participantId,
      before: {'currentGroupId': oldGroupId, 'currentGroupName': oldGroupName},
      after: {'currentGroupId': null, 'currentGroupName': null},
      timestamp: now,
    );
    await batch.commit();
  }
}
