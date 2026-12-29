import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/group_lift_repository.dart';
import 'firebase_doc_helpers.dart';
import 'firebase_group_service.dart';
import 'firebase_lift_service.dart';
import 'firebase_participant_service.dart';

class FirebaseGroupLiftRepository implements GroupLiftRepository {
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseLiftService _lifts;
  late final FirebaseParticipantService _participants;
  late final FirebaseGroupService _groups;
  static const _uuid = Uuid();

  FirebaseGroupLiftRepository({
    FirebaseFirestore? db,
    FirebaseStorage? storage,
  })  : _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _lifts = FirebaseLiftService(db ?? FirebaseFirestore.instance) {
    _participants = FirebaseParticipantService(_db, _lifts);
    _groups = FirebaseGroupService(_db, _storage, _lifts, _uuid);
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
  }) =>
      _groups.createSkiGroup(
        campId: campId,
        name: name,
        instructorUid: instructorUid,
        instructorName: instructorName,
        photoBytes: photoBytes,
        instructorUser: instructorUser,
        ensureEnrolled: ensureEnrolled,
      );

  @override
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) =>
      _groups.updateGroupPhoto(
        campId: campId,
        groupId: groupId,
        photoBytes: photoBytes,
      );

  @override
  Future<void> renameSkiGroup({
    required String campId,
    required String groupId,
    required String newName,
    required String actorUid,
    required String actorName,
  }) =>
      _groups.renameSkiGroup(
        campId: campId,
        groupId: groupId,
        newName: newName,
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<List<String>> deleteSkiGroup({
    required String campId,
    required String groupId,
    required String actorUid,
    required String actorName,
  }) =>
      _groups.deleteSkiGroup(
        campId: campId,
        groupId: groupId,
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<void> restoreSkiGroup({
    required String campId,
    required SkiGroup group,
    required List<String> memberParticipantIds,
    required String actorUid,
    required String actorName,
  }) =>
      _groups.restoreSkiGroup(
        campId: campId,
        group: group,
        memberParticipantIds: memberParticipantIds,
        actorUid: actorUid,
        actorName: actorName,
      );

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
