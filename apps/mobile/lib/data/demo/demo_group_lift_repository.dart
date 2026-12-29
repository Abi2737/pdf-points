import 'dart:convert';
import 'dart:typed_data';

import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/group_lift_repository.dart';
import 'demo_lift_operations.dart';
import 'demo_store.dart';

class LocalDemoGroupLiftRepository implements GroupLiftRepository {
  final LocalDemoStore _store;
  late final LocalDemoLiftOperations _lifts;

  LocalDemoGroupLiftRepository(this._store)
      : _lifts = LocalDemoLiftOperations(_store);

  @override
  Stream<List<Participant>> watchParticipants(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.participants ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.participants ?? const [];
    }
  }

  @override
  Stream<List<SkiGroup>> watchGroups(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.groups ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.groups ?? const [];
    }
  }

  @override
  Stream<List<LiftEvent>> watchLiftEvents(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.liftEvents ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.liftEvents ?? const [];
    }
  }

  @override
  Stream<List<SkiCard>> watchCards(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.cards ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.cards ?? const [];
    }
  }

  @override
  Stream<List<GroupTransferNotice>> watchTransferNotices(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.transferNotices ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.transferNotices ?? const [];
    }
  }

  @override
  Stream<Map<String, GlobalLiftPointOverride>> watchGlobalLiftPoints() async* {
    await _store.ensureLoaded();
    yield Map<String, GlobalLiftPointOverride>.unmodifiable(
      _store.globalLiftPoints,
    );
    await for (final _ in _store.changes) {
      yield Map<String, GlobalLiftPointOverride>.unmodifiable(
        _store.globalLiftPoints,
      );
    }
  }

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
    await _store.ensureLoaded();
    final b = _store.bundles[campId]!;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = 'grp-${DateTime.now().microsecondsSinceEpoch}';
    final photoUrl = photoBytes != null
        ? 'data:image/jpeg;base64,${base64Encode(photoBytes)}'
        : null;
    final group = SkiGroup(
      id: id,
      name: name.trim(),
      instructorUid: instructorUid,
      instructorName: instructorName,
      photoUrl: photoUrl,
      createdAt: now,
    );
    var foundInstructorPart = false;
    final nextParticipants = b.participants.map((p) {
      if (p.isInstructor &&
          (p.linkedUserId == instructorUid || p.id == instructorUid)) {
        foundInstructorPart = true;
        return p.copyWith(currentGroupId: id, currentGroupName: group.name);
      }
      return p;
    }).toList();

    if (ensureEnrolled && !foundInstructorPart && instructorUser != null) {
      nextParticipants.add(
        Participant(
          id: instructorUid,
          sortOrder: 1099,
          firstName: instructorUser.firstName,
          lastName: instructorUser.lastName,
          phone: instructorUser.phone,
          email: instructorUser.email,
          isInstructor: true,
          linkedUserId: instructorUid,
          currentGroupId: id,
          currentGroupName: group.name,
        ),
      );
    }

    final nextCamp = (ensureEnrolled &&
            !b.camp.instructorIds.contains(instructorUid) &&
            !b.camp.managerIds.contains(instructorUid))
        ? b.camp.copyWith(
            instructorIds: [...b.camp.instructorIds, instructorUid],
          )
        : b.camp;

    _store.bundles[campId] = b.copyWith(
      camp: nextCamp,
      groups: [...b.groups, group],
      participants: nextParticipants,
    );
    await _store.persist();
    return group;
  }

  @override
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return null;
    final dataUri = 'data:image/jpeg;base64,${base64Encode(photoBytes)}';
    final nextGroups = b.groups
        .map((g) => g.id == groupId ? g.copyWith(photoUrl: dataUri) : g)
        .toList();
    _store.bundles[campId] = b.copyWith(groups: nextGroups);
    await _store.persist();
    return dataUri;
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
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;

    Participant? moving;
    for (final p in b.participants) {
      if (p.id == participantId) {
        moving = p;
        break;
      }
    }

    final nextNotices = List<GroupTransferNotice>.from(b.transferNotices);
    if (moving != null &&
        moving.currentGroupId != null &&
        moving.currentGroupId != groupId) {
      String? fromInstructorUid;
      for (final g in b.groups) {
        if (g.id == moving.currentGroupId) {
          fromInstructorUid = g.instructorUid;
          break;
        }
      }
      final now = DateTime.now().toUtc().toIso8601String();
      nextNotices.insert(
        0,
        GroupTransferNotice(
          id: 'tr-${DateTime.now().microsecondsSinceEpoch}',
          participantId: moving.id,
          participantName: moving.fullName,
          fromGroupId: moving.currentGroupId,
          fromGroupName: moving.currentGroupName,
          fromInstructorUid: fromInstructorUid,
          toGroupId: groupId,
          toGroupName: groupName,
          movedByUid: actorUid,
          movedByName: actorName,
          createdAt: now,
        ),
      );
    }

    final nextParticipants = b.participants.map((p) {
      if (p.id != participantId) return p;
      return p.copyWith(
        currentGroupId: groupId,
        currentGroupName: groupName,
        phone: (phone != null && phone.trim().isNotEmpty)
            ? phone.trim()
            : p.phone,
      );
    }).toList();
    _store.bundles[campId] = b.copyWith(
      participants: nextParticipants,
      transferNotices: nextNotices,
    );
    await _store.persist();
  }

  @override
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final nextParticipants = b.participants.map((p) {
      if (p.id != participantId) return p;
      return p.copyWith(currentGroupId: null, currentGroupName: null);
    }).toList();
    _store.bundles[campId] = b.copyWith(participants: nextParticipants);
    await _store.persist();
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
    await _store.ensureLoaded();
    final b = _store.bundles[campId]!;
    final maxSort = b.participants
        .where((p) => !p.isInstructor)
        .fold<int>(0, (m, p) => p.sortOrder > m ? p.sortOrder : m);
    final participant = Participant(
      id: 'p-inst-${DateTime.now().microsecondsSinceEpoch}',
      sortOrder: maxSort + 1,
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
    _store.bundles[campId] = b.copyWith(
      participants: [...b.participants, participant],
    );
    await _store.persist();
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
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final nextParticipants = b.participants.map((p) {
      if (p.id != participantId) return p;
      return p.copyWith(
        phone: phone?.trim().isNotEmpty == true ? phone!.trim() : null,
        comment: comment?.trim().isNotEmpty == true ? comment!.trim() : null,
      );
    }).toList();
    _store.bundles[campId] = b.copyWith(participants: nextParticipants);
    await _store.persist();
  }

  @override
  Future<void> acknowledgeTransferNotice({
    required String campId,
    required String noticeId,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final nextNotices = b.transferNotices
        .map(
          (n) => n.id == noticeId
              ? n.copyWith(acknowledged: true, acknowledgedAt: now)
              : n,
        )
        .toList();
    _store.bundles[campId] = b.copyWith(transferNotices: nextNotices);
    await _store.persist();
  }

  @override
  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
    required String actorName,
  }) =>
      _lifts.addLiftEvents(campId: campId, events: events);

  @override
  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) =>
      _lifts.softDeleteLiftEvents(campId: campId, eventIds: [eventId]);

  @override
  Future<void> softDeleteLiftEvents({
    required String campId,
    required List<String> eventIds,
    required String actorUid,
    required String actorName,
  }) =>
      _lifts.softDeleteLiftEvents(campId: campId, eventIds: eventIds);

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
      _lifts.confirmAllLiftPoints(
        campId: campId,
        liftPointsById: {liftId: newPoints},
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
        actorName: actorName,
        updateTodaysCampEvents: updateTodaysCampEvents,
        dayIso: dayIso,
      );
}
