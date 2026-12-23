import 'dart:convert';
import 'dart:typed_data';

import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/group_lift_repository.dart';
import 'demo_store.dart';

class LocalDemoGroupLiftRepository implements GroupLiftRepository {
  final LocalDemoStore _store;

  LocalDemoGroupLiftRepository(this._store);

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
    final nextParticipants = b.participants.map((p) {
      if (p.isInstructor &&
          (p.linkedUserId == instructorUid || p.id == instructorUid)) {
        return p.copyWith(currentGroupId: id, currentGroupName: group.name);
      }
      return p;
    }).toList();
    _store.bundles[campId] = b.copyWith(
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
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    _store.bundles[campId] = b.copyWith(
      liftEvents: [...events, ...b.liftEvents],
    );
    await _store.persist();
  }

  @override
  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) =>
      softDeleteLiftEvents(
        campId: campId,
        eventIds: [eventId],
        actorUid: actorUid,
        actorName: actorName,
      );

  @override
  Future<void> softDeleteLiftEvents({
    required String campId,
    required List<String> eventIds,
    required String actorUid,
    required String actorName,
  }) async {
    if (eventIds.isEmpty) return;
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final idSet = eventIds.toSet();
    final now = DateTime.now().toIso8601String();
    final next = b.liftEvents
        .map(
          (e) => idSet.contains(e.id)
              ? e.copyWith(deleted: true, updatedAt: now)
              : e,
        )
        .toList();
    _store.bundles[campId] = b.copyWith(liftEvents: next);
    await _store.persist();
  }

  @override
  Future<void> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
  }) async {
    await _store.ensureLoaded();
    final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    _store.globalLiftPoints[liftId] = (points: newPoints, verifiedDay: todayIso);
    for (final entry in _store.bundles.entries.toList()) {
      final b = entry.value;
      final nextLifts = b.camp.lifts
          .map(
            (l) => l.id == liftId
                ? l.copyWith(defaultPoints: newPoints, verifiedDay: todayIso)
                : l,
          )
          .toList();
      _store.bundles[entry.key] = b.copyWith(
        camp: b.camp.copyWith(lifts: nextLifts),
      );
    }
    await _store.persist();
  }
}
