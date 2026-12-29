import 'dart:convert';
import 'dart:typed_data';

import '../../domain/models/camp_models.dart';
import 'demo_store.dart';

/// Encapsulates ski group lifecycle mutations for [LocalDemoGroupLiftRepository].
class DemoGroupOperations {
  final LocalDemoStore _store;

  const DemoGroupOperations(this._store);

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

  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return null;
    final photoUrl = 'data:image/jpeg;base64,${base64Encode(photoBytes)}';
    final nextGroups = b.groups
        .map((g) => g.id == groupId ? g.copyWith(photoUrl: photoUrl) : g)
        .toList();
    _store.bundles[campId] = b.copyWith(groups: nextGroups);
    await _store.persist();
    return photoUrl;
  }

  Future<void> renameSkiGroup({
    required String campId,
    required String groupId,
    required String newName,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final trimmed = newName.trim();
    final nextGroups = b.groups
        .map((g) => g.id == groupId ? g.copyWith(name: trimmed) : g)
        .toList();
    final nextParticipants = b.participants
        .map(
          (p) => p.currentGroupId == groupId
              ? p.copyWith(currentGroupName: trimmed)
              : p,
        )
        .toList();
    _store.bundles[campId] = b.copyWith(
      groups: nextGroups,
      participants: nextParticipants,
    );
    await _store.persist();
  }

  Future<List<String>> deleteSkiGroup({
    required String campId,
    required String groupId,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return const [];
    final affectedIds = <String>[];
    final nextParticipants = b.participants.map((p) {
      if (p.currentGroupId == groupId) {
        affectedIds.add(p.id);
        return p.copyWith(currentGroupId: null, currentGroupName: null);
      }
      return p;
    }).toList();
    final nextGroups = b.groups.where((g) => g.id != groupId).toList();
    _store.bundles[campId] = b.copyWith(
      groups: nextGroups,
      participants: nextParticipants,
    );
    await _store.persist();
    return affectedIds;
  }

  Future<void> restoreSkiGroup({
    required String campId,
    required SkiGroup group,
    required List<String> memberParticipantIds,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final idSet = memberParticipantIds.toSet();
    final alreadyExists = b.groups.any((g) => g.id == group.id);
    final nextGroups = alreadyExists ? b.groups : [...b.groups, group];
    final nextParticipants = b.participants.map((p) {
      if (idSet.contains(p.id)) {
        return p.copyWith(
          currentGroupId: group.id,
          currentGroupName: group.name,
        );
      }
      return p;
    }).toList();
    _store.bundles[campId] = b.copyWith(
      groups: nextGroups,
      participants: nextParticipants,
    );
    await _store.persist();
  }
}
