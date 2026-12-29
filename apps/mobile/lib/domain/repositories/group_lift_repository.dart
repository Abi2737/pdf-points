import 'dart:typed_data';

import '../models/camp_models.dart';
import '../models/lift_models.dart';
import '../models/tracking_models.dart';

typedef GlobalLiftPointOverride = ({
  int? points,
  String? verifiedDay,
  String? verifiedByName,
});

/// Backend-agnostic interface for ski groups, participants, transfers, cards, and lift events.
abstract class GroupLiftRepository {
  Stream<List<Participant>> watchParticipants(String campId);
  Stream<List<SkiGroup>> watchGroups(String campId);
  Stream<List<LiftEvent>> watchLiftEvents(String campId);
  Stream<List<SkiCard>> watchCards(String campId);
  Stream<List<GroupTransferNotice>> watchTransferNotices(String campId);
  Stream<Map<String, GlobalLiftPointOverride>> watchGlobalLiftPoints();

  /// Creates a ski group for an instructor in the camp (with optional group selfie photo).
  /// When [ensureEnrolled] is true (e.g. an Admin creating a group in a camp where they
  /// are not yet listed in `instructorIds`), also enrolls them and creates their instructor
  /// participant entry if missing.
  Future<SkiGroup> createSkiGroup({
    required String campId,
    required String name,
    required String instructorUid,
    required String instructorName,
    Uint8List? photoBytes,
    AppUser? instructorUser,
    bool ensureEnrolled = false,
  });

  /// Updates an existing ski group's photo.
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  });

  /// Renames an existing ski group and updates `currentGroupName` on its members.
  Future<void> renameSkiGroup({
    required String campId,
    required String groupId,
    required String newName,
    required String actorUid,
    required String actorName,
  });

  /// Deletes a ski group, unassigns all participants currently in that group
  /// (leaving their lift events intact), and returns the IDs of unassigned
  /// participants so the deletion can be undone cleanly.
  Future<List<String>> deleteSkiGroup({
    required String campId,
    required String groupId,
    required String actorUid,
    required String actorName,
  });

  /// Restores a previously deleted ski group and re-assigns [memberParticipantIds]
  /// back into it (used for Undo SnackBar).
  Future<void> restoreSkiGroup({
    required String campId,
    required SkiGroup group,
    required List<String> memberParticipantIds,
    required String actorUid,
    required String actorName,
  });

  /// Moves a participant into [groupId] / [groupName], optionally saving a newly entered [phone].
  /// If the participant belonged to another instructor's group, records a [GroupTransferNotice].
  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
    String? phone,
  });

  /// Removes a participant from their current group (marks them Unassigned so another
  /// instructor can pick them up, even when offline).
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  });

  /// Adds a missing student directly from the slope (`addedByInstructor: true`).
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
  });

  /// Updates a participant's phone and/or notes (with optional actor attribution for `auditLogs`).
  Future<void> updateParticipantDetails({
    required String campId,
    required String participantId,
    String? phone,
    String? comment,
    String? actorUid,
    String? actorName,
  });

  /// Marks an in-app group transfer notification as acknowledged.
  Future<void> acknowledgeTransferNotice({
    required String campId,
    required String noticeId,
  });

  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
    required String actorName,
  });

  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  });

  /// Soft-deletes a batch of lift events atomically (used for Undo after saving a lift).
  Future<void> softDeleteLiftEvents({
    required String campId,
    required List<String> eventIds,
    required String actorUid,
    required String actorName,
  });

  /// Updates a lift's point value globally in `lift-points` and marks it verified for today.
  /// When [updateTodaysCampEvents] is true and [campId] / [dayIso] are provided,
  /// also retroactively updates all non-deleted points-mode lift events for [liftId] on [dayIso].
  /// Returns the number of retroactively updated lift events (0 if none).
  Future<int> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  });

  /// Confirms/updates multiple lifts globally in `lift-points` for today in one atomic batch.
  /// Optionally also retroactively updates today's lift events in [campId] on [dayIso]
  /// for any lift whose points changed when [updateTodaysCampEvents] is true.
  Future<int> confirmAllLiftPoints({
    required String campId,
    required Map<String, int> liftPointsById,
    required String actorUid,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  });
}
