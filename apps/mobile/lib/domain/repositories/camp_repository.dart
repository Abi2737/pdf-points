import 'dart:typed_data';

import '../logic/excel_camp_parser.dart';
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
  Future<AppUser> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  });
  Future<AppUser?> signInWithGoogle();
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  });
  Future<String?> updateProfilePhoto({required Uint8List bytes});
  Future<void> updateSelfProfile({
    required String firstName,
    required String lastName,
    String? phone,
  });
  Future<void> signOut();
}

/// Backend-agnostic Camp Data interface (NAS/Docker portable — zero Firebase imports in UI).
abstract class CampDataRepository {
  bool get isDemoMode;

  Stream<List<Camp>> watchEnrolledCamps(String userUid, {bool isAdmin = false});

  /// For already-verified active users: validates an expiring `campInvites/{code}` and enrolls
  /// [user] directly in the target camp. Throws a FormatException (`INVALID_CODE` / `EXPIRED_CODE`).
  Future<Camp?> joinCampByCode({required String joinCode, required AppUser user});

  /// For unverified pending accounts (`active == false`): validates an expiring `campInvites/{code}`.
  /// - If the camp has `allowDirectInstructorJoin` (`campInvites/{code}.autoApprove == true`),
  ///   immediately activates the user, enrolls them in the camp, and returns `autoApproved: true`.
  /// - Otherwise links the account as a pending approval request for that camp (`autoApproved: false`).
  Future<({String campId, String campName, bool autoApproved})> submitCampVerificationRequest({
    required String joinCode,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  });

  /// Live stream of all unverified accounts that submitted a valid camp invite code (`active == false && requestedCampId != null`).
  Stream<List<AppUser>> watchPendingCampRequests();

  /// Approves a pending instructor request (`active: true`, clears `requested*`, and auto-enrolls them in `requestedCampId`).
  Future<void> approvePendingUser({
    required AppUser pendingUser,
    required AppUser actor,
  });

  /// Rejects a pending camp verification request while preserving the user's
  /// account and personal details (first name, last name, phone).
  Future<void> rejectPendingUser({
    required String uid,
    required String campName,
  });

  /// Admin-only: blocks a non-instructor/participant account (`blocked: true`),
  /// clears pending camp request fields, and releases its phone lookup entry.
  Future<void> blockPendingUser({
    required String uid,
    String? phone,
  });

  /// Admin-only: unblocks a blocked account (`blocked: false`, keeps `active: false`
  /// so the user returns to the unverified screen and can re-submit a camp invite code).
  Future<void> unblockUser({
    required String uid,
  });

  /// Admin-only: deletes a user's Firestore profile (`users/{uid}`) and releases
  /// their `phoneLookup` entry (Firebase Auth credentials remain until deleted from
  /// Firebase Console or a Web Admin Cloud Function).
  Future<void> deleteUserProfile({
    required String uid,
    String? phone,
  });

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

  /// Adds a missing student directly from the slope (marked with `addedByInstructor: true`
  /// and `createdByUid: actorUid` so reception spots them in Admin/Excel and can undo if needed).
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

  /// Admin or Camp Manager: imports a parsed `.xlsx` camp directly into private Firestore + creates its expiring `campInvites/{code}`.
  Future<Camp> importExcelCamp({
    required ParsedExcelCamp parsed,
    required AppUser adminUser,
  });

  /// Admin or Camp Manager: creates a new camp manually (automatically enrolling [creator] in `managerIds` and `instructorIds`).
  Future<Camp> createManualCamp({
    required Camp camp,
    required DateTime inviteExpiresAt,
    required AppUser creator,
  });

  /// Reads the expiration date of a camp's invite code from `campInvites/{code}`.
  Future<DateTime?> getCampInviteExpiry(String joinCode);

  /// Admin or Camp Lead (`managerIds`): updates camp metadata, pricing, skiDays, status, enrolled instructors/managers, and syncs `campInvites/{code}`.
  Future<void> updateCamp({
    required Camp updatedCamp,
    String? previousJoinCode,
    DateTime? inviteExpiresAt,
    required AppUser adminUser,
  });

  /// Admin-only: permanently deletes a camp, its subcollections, and its invite code.
  Future<void> deleteCamp({
    required String campId,
    String? joinCode,
  });

  /// Admin or Camp Manager: lists all users (pending, active, deactivated, blocked).
  Future<List<AppUser>> listAllUsers();

  /// Live map of `uid -> AppUser` for displaying real-time account status badges
  /// (deactivated / blocked warnings) across camps, groups, and user management screens.
  Stream<Map<String, AppUser>> watchUserProfiles();

  /// Admin-only: activates/reactivates (`active: true, deactivated: false`) or
  /// deactivates (`active: false, deactivated: true`) an account.
  Future<void> setUserActiveStatus({
    required String uid,
    required bool active,
    AppUser? actor,
  });

  /// Admin-only: changes a user's global role (`admin`, `camp_manager`, `instructor`).
  Future<void> setUserRole({
    required String uid,
    required UserRole role,
  });

  Future<void> resetDemoData();
}

