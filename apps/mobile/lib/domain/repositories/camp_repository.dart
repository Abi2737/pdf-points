import 'dart:typed_data';

import '../models/camp_models.dart';
import '../models/lift_models.dart';
import '../models/tracking_models.dart';

class CampBundle {
  final Camp camp;
  final List<Participant> participants;
  final List<SkiGroup> groups;
  final List<LiftEvent> liftEvents;
  final List<SkiCard> cards;
  final List<CampAlert> alerts;
  final List<GroupTransferNotice> transferNotices;
  final List<LiveLocation> liveLocations;
  final List<GpxTrack> gpxTracks;

  const CampBundle({
    required this.camp,
    required this.participants,
    required this.groups,
    required this.liftEvents,
    required this.cards,
    required this.alerts,
    this.transferNotices = const [],
    this.liveLocations = const [],
    this.gpxTracks = const [],
  });

  CampBundle copyWith({
    Camp? camp,
    List<Participant>? participants,
    List<SkiGroup>? groups,
    List<LiftEvent>? liftEvents,
    List<SkiCard>? cards,
    List<CampAlert>? alerts,
    List<GroupTransferNotice>? transferNotices,
    List<LiveLocation>? liveLocations,
    List<GpxTrack>? gpxTracks,
  }) {
    return CampBundle(
      camp: camp ?? this.camp,
      participants: participants ?? this.participants,
      groups: groups ?? this.groups,
      liftEvents: liftEvents ?? this.liftEvents,
      cards: cards ?? this.cards,
      alerts: alerts ?? this.alerts,
      transferNotices: transferNotices ?? this.transferNotices,
      liveLocations: liveLocations ?? this.liveLocations,
      gpxTracks: gpxTracks ?? this.gpxTracks,
    );
  }
}

/// Backend-agnostic Authentication interface (Firebase now, NAS/Docker API later).
abstract class AuthRepository {
  Stream<AppUser?> watchCurrentUser();
  AppUser? get currentUser;
  Future<AppUser> signInWithEmail({required String email, required String password});
  Future<AppUser?> signInWithGoogle();
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  });
  Future<String?> updateProfilePhoto({required Uint8List bytes});
  Future<void> signOut();
}

/// Backend-agnostic Camp Data interface (NAS/Docker portable — zero Firebase imports in UI).
abstract class CampDataRepository {
  bool get isDemoMode;

  Stream<List<Camp>> watchEnrolledCamps(String userUid);
  Future<Camp?> joinCampByCode({required String joinCode, required AppUser user});

  Stream<CampBundle?> watchCampBundle(String campId);

  /// Creates a ski group for an instructor in the camp (with optional group selfie photo).
  Future<SkiGroup> createSkiGroup({
    required String campId,
    required String name,
    required String instructorUid,
    required String instructorName,
    Uint8List? photoBytes,
  });

  /// Updates an existing ski group's photo.
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  });

  /// Moves a participant into [groupId] / [groupName]. If the participant belonged
  /// to another instructor's group, records a [GroupTransferNotice] for the previous instructor.
  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
  });

  /// Removes a participant from their current group (marks them Unassigned so another
  /// instructor can pick them up, even when offline).
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  });

  /// Adds a missing student directly from the slope (marked with `addedByInstructor: true`
  /// so reception spots them in Admin/Excel).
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

  /// Updates a participant's phone and/or notes.
  Future<void> updateParticipantDetails({
    required String campId,
    required String participantId,
    String? phone,
    String? comment,
  });

  /// Marks an in-app group transfer notification as acknowledged ("Am înțeles").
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

  Future<void> addAlert({
    required String campId,
    required CampAlert alert,
  });

  Future<void> resolveAlert({
    required String campId,
    required String alertId,
  });

  /// Updates a lift's point value globally in `lift-points` and marks it verified for today.
  Future<void> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
  });

  /// Publishes an instructor's latest location pin (throttled every ~3 min, or 30s in Search Boost).
  Future<void> upsertLiveLocation({
    required String campId,
    required LiveLocation location,
  });

  /// Uploads a GPX 1.1 track to Firebase Storage and saves its metadata & simplified polyline.
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  });

  /// Admin-only tool: strips legacy v1 fields from `users`, removes `todays-pending-lifts-update`
  /// & legacy v1 camps, and seeds the global `lift-points` collection with Poiana Brașov defaults.
  Future<AdminCleanupSummary> cleanupLegacyV1Data({required AppUser adminUser});

  /// Admin-only tool: creates a ready-to-test v2 Poiana Brașov camp in Firestore enrolled for [adminUser].
  Future<Camp> seedV2TestCamp({required AppUser adminUser});

  Future<void> resetDemoData();
}

class AdminCleanupSummary {
  final int usersCleaned;
  final int legacyCampsDeleted;
  final int pendingUpdatesDeleted;
  final int liftPointsSeeded;

  const AdminCleanupSummary({
    required this.usersCleaned,
    required this.legacyCampsDeleted,
    required this.pendingUpdatesDeleted,
    required this.liftPointsSeeded,
  });
}
