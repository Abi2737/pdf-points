import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/group_lift_repository.dart';
import 'firebase_doc_helpers.dart';
import 'firebase_lift_service.dart';
import 'firebase_participant_service.dart';

class FirebaseGroupLiftRepository implements GroupLiftRepository {
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseLiftService _lifts;
  late final FirebaseParticipantService _participants;
  static const _uuid = Uuid();

  FirebaseGroupLiftRepository({
    FirebaseFirestore? db,
    FirebaseStorage? storage,
  })  : _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _lifts = FirebaseLiftService(db ?? FirebaseFirestore.instance) {
    _participants = FirebaseParticipantService(_db, _lifts);
  }

  @override
  Stream<List<Participant>> watchParticipants(String campId) =>
      _participants.watchParticipants(campId);

  @override
  Stream<List<SkiGroup>> watchGroups(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('groups')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => SkiGroup.fromJson(normalizeFirestoreDoc(d.id, d.data())))
              .toList(),
        );
  }

  @override
  Stream<List<GroupTransferNotice>> watchTransferNotices(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('groupTransfers')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(
            (d) => GroupTransferNotice.fromJson(
              normalizeFirestoreDoc(d.id, d.data()),
            ),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Stream<List<LiftEvent>> watchLiftEvents(String campId) =>
      _lifts.watchLiftEvents(campId);

  @override
  Stream<List<SkiCard>> watchCards(String campId) => _lifts.watchCards(campId);

  @override
  Stream<Map<String, GlobalLiftPointOverride>> watchGlobalLiftPoints() =>
      _lifts.watchGlobalLiftPoints();

  @override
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

  @override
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

  @override
  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
    String? phone,
  }) =>
      _participants.assignParticipantToGroup(
        campId: campId,
        participantId: participantId,
        groupId: groupId,
        groupName: groupName,
        actorUid: actorUid,
        actorName: actorName,
        phone: phone,
      );

  @override
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  }) =>
      _participants.removeParticipantFromGroup(
        campId: campId,
        participantId: participantId,
        actorUid: actorUid,
        actorName: actorName,
      );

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
  }) =>
      _participants.addParticipantByInstructor(
        campId: campId,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        comment: comment,
        groupId: groupId,
        groupName: groupName,
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<void> updateParticipantDetails({
    required String campId,
    required String participantId,
    String? phone,
    String? comment,
    String? actorUid,
    String? actorName,
  }) =>
      _participants.updateParticipantDetails(
        campId: campId,
        participantId: participantId,
        phone: phone,
        comment: comment,
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
    required String actorName,
  }) =>
      _lifts.addLiftEvents(campId: campId, events: events, actorName: actorName);

  @override
  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) =>
      _lifts.softDeleteLiftEvent(
        campId: campId,
        eventId: eventId,
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<void> softDeleteLiftEvents({
    required String campId,
    required List<String> eventIds,
    required String actorUid,
    required String actorName,
  }) =>
      _lifts.softDeleteLiftEvents(
        campId: campId,
        eventIds: eventIds,
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<int> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  }) =>
      _lifts.updateLiftDefaultPoints(
        campId: campId,
        liftId: liftId,
        newPoints: newPoints,
        actorUid: actorUid,
        actorName: actorName,
        updateTodaysCampEvents: updateTodaysCampEvents,
        dayIso: dayIso,
      );

  @override
  Future<int> confirmAllLiftPoints({
    required String campId,
    required Map<String, int> liftPointsById,
    required String actorUid,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  }) =>
      _lifts.confirmAllLiftPoints(
        campId: campId,
        liftPointsById: liftPointsById,
        actorUid: actorUid,
        actorName: actorName,
        updateTodaysCampEvents: updateTodaysCampEvents,
        dayIso: dayIso,
      );
}
