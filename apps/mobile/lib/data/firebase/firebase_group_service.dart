import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/camp_models.dart';
import 'firebase_lift_service.dart';

/// Encapsulates Firestore + Storage ski group lifecycle operations for
/// [FirebaseGroupLiftRepository].
class FirebaseGroupService {
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseLiftService _lifts;
  final Uuid _uuid;

  FirebaseGroupService(this._db, this._storage, this._lifts, this._uuid);

  Future<SkiGroup> createSkiGroup({
    required String campId,
    required String name,
    required String instructorUid,
    required String instructorName,
    Uint8List? photoBytes,
    AppUser? instructorUser,
    bool ensureEnrolled = false,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final groupId = 'grp-${_uuid.v4().substring(0, 8)}';
    final now = DateTime.now().toUtc().toIso8601String();
    String? photoUrl;
    if (photoBytes != null) {
      final storageRef =
          _storage.ref('camps/$campId/groups/$groupId/cover.jpg');
      await storageRef.putData(
        photoBytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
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
    if (ensureEnrolled) {
      batch.update(campRef, {
        'instructorIds': FieldValue.arrayUnion([instructorUid]),
      });
      if (instructorUser != null) {
        final partRef = campRef.collection('participants').doc(instructorUid);
        var exists = false;
        try {
          exists = (await partRef.get()).exists;
        } catch (_) {}
        if (exists) {
          batch.update(partRef, {
            'currentGroupId': groupId,
            'currentGroupName': group.name,
          });
        } else {
          final instrPart = Participant(
            id: instructorUid,
            sortOrder: 1099,
            firstName: instructorUser.firstName,
            lastName: instructorUser.lastName,
            phone: instructorUser.phone,
            email: instructorUser.email,
            isInstructor: true,
            linkedUserId: instructorUid,
            currentGroupId: groupId,
            currentGroupName: group.name,
          );
          batch.set(partRef, instrPart.toJson());
        }
      }
    }
    _lifts.addAudit(
      batch,
      campRef,
      actorUid: instructorUid,
      actorName: instructorName,
      action: 'GROUP_CREATED',
      entityType: 'group',
      entityId: groupId,
      after: {'name': group.name},
      timestamp: now,
    );
    await batch.commit();
    return group;
  }

  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) async {
    final storageRef = _storage.ref('camps/$campId/groups/$groupId/cover.jpg');
    await storageRef.putData(
      photoBytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    final url = await storageRef.getDownloadURL();
    await _db
        .collection('camps')
        .doc(campId)
        .collection('groups')
        .doc(groupId)
        .update({'photoUrl': url});
    return url;
  }

  Future<void> renameSkiGroup({
    required String campId,
    required String groupId,
    required String newName,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final trimmed = newName.trim();
    final now = DateTime.now().toUtc().toIso8601String();
    final membersSnap = await campRef
        .collection('participants')
        .where('currentGroupId', isEqualTo: groupId)
        .get();
    final batch = _db.batch();
    batch.update(campRef.collection('groups').doc(groupId), {'name': trimmed});
    for (final doc in membersSnap.docs) {
      batch.update(doc.reference, {'currentGroupName': trimmed});
    }
    _lifts.addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'GROUP_RENAMED',
      entityType: 'group',
      entityId: groupId,
      after: {'name': trimmed},
      timestamp: now,
    );
    await batch.commit();
  }

  Future<List<String>> deleteSkiGroup({
    required String campId,
    required String groupId,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final now = DateTime.now().toUtc().toIso8601String();
    final membersSnap = await campRef
        .collection('participants')
        .where('currentGroupId', isEqualTo: groupId)
        .get();
    final affectedIds = membersSnap.docs.map((d) => d.id).toList();
    final batch = _db.batch();
    batch.delete(campRef.collection('groups').doc(groupId));
    for (final doc in membersSnap.docs) {
      batch.update(doc.reference, {
        'currentGroupId': null,
        'currentGroupName': null,
      });
    }
    _lifts.addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'GROUP_DELETED',
      entityType: 'group',
      entityId: groupId,
      after: {'unassignedCount': affectedIds.length},
      timestamp: now,
    );
    await batch.commit();
    return affectedIds;
  }

  Future<void> restoreSkiGroup({
    required String campId,
    required SkiGroup group,
    required List<String> memberParticipantIds,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = _db.batch();
    batch.set(campRef.collection('groups').doc(group.id), group.toJson());
    for (final pid in memberParticipantIds) {
      batch.update(campRef.collection('participants').doc(pid), {
        'currentGroupId': group.id,
        'currentGroupName': group.name,
      });
    }
    _lifts.addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'GROUP_RESTORED',
      entityType: 'group',
      entityId: group.id,
      after: {'name': group.name, 'restoredMembers': memberParticipantIds.length},
      timestamp: now,
    );
    await batch.commit();
  }
}
