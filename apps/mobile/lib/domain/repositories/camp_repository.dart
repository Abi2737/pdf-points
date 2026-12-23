import '../logic/excel_camp_parser.dart';
import '../models/camp_models.dart';
import '../models/lift_models.dart';
import '../models/tracking_models.dart';

export 'auth_repository.dart';
export 'group_lift_repository.dart';
export 'tracking_alert_repository.dart';
export 'user_admin_repository.dart';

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

/// Backend-agnostic Camp Lifecycle & Invite Enrollment interface.
abstract class CampRepository {
  bool get isDemoMode;

  Stream<List<Camp>> watchEnrolledCamps(String userUid, {bool isAdmin = false});

  Stream<Camp?> watchCamp(String campId);

  /// For already-verified active users: validates an expiring `campInvites/{code}` and enrolls
  /// [user] directly in the target camp. Throws FormatException (`INVALID_CODE` / `EXPIRED_CODE`).
  Future<Camp?> joinCampByCode({
    required String joinCode,
    required AppUser user,
  });

  /// For unverified pending accounts (`active == false`): validates an expiring `campInvites/{code}`.
  /// - If the camp has `allowDirectInstructorJoin` (`autoApprove == true`), immediately activates
  ///   and enrolls the user (`autoApproved: true`).
  /// - Otherwise links the account as a pending approval request (`autoApproved: false`).
  Future<({String campId, String campName, bool autoApproved})>
      submitCampVerificationRequest({
    required String joinCode,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  });

  /// Admin or Camp Manager: imports a parsed `.xlsx` camp into Firestore + creates `campInvites/{code}`.
  Future<Camp> importExcelCamp({
    required ParsedExcelCamp parsed,
    required AppUser adminUser,
  });

  /// Admin or Camp Manager: creates a new camp manually (enrolling [creator] as manager & instructor).
  Future<Camp> createManualCamp({
    required Camp camp,
    required DateTime inviteExpiresAt,
    required AppUser creator,
  });

  /// Reads the expiration date of a camp's invite code from `campInvites/{code}`.
  Future<DateTime?> getCampInviteExpiry(String joinCode);

  /// Admin or Camp Lead (`managerIds`): updates camp metadata, skiDays, status, enrolled staff,
  /// and syncs `campInvites/{code}`.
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

  Future<void> resetDemoData();
}
