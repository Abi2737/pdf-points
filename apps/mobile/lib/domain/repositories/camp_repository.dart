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

  const CampBundle({
    required this.camp,
    required this.participants,
    required this.groups,
    required this.liftEvents,
    required this.cards,
    required this.alerts,
  });

  CampBundle copyWith({
    Camp? camp,
    List<Participant>? participants,
    List<SkiGroup>? groups,
    List<LiftEvent>? liftEvents,
    List<SkiCard>? cards,
    List<CampAlert>? alerts,
  }) {
    return CampBundle(
      camp: camp ?? this.camp,
      participants: participants ?? this.participants,
      groups: groups ?? this.groups,
      liftEvents: liftEvents ?? this.liftEvents,
      cards: cards ?? this.cards,
      alerts: alerts ?? this.alerts,
    );
  }
}

/// Backend-agnostic Authentication interface (Firebase now, NAS/Docker API later).
abstract class AuthRepository {
  Stream<AppUser?> watchCurrentUser();
  AppUser? get currentUser;
  Future<AppUser> signInWithEmail({required String email, required String password});
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  });
  Future<void> signOut();
}

/// Backend-agnostic Camp Data interface (NAS/Docker portable — zero Firebase imports in UI).
abstract class CampDataRepository {
  bool get isDemoMode;

  Stream<List<Camp>> watchEnrolledCamps(String userUid);
  Future<Camp?> joinCampByCode({required String joinCode, required AppUser user});

  Stream<CampBundle?> watchCampBundle(String campId);

  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
  });

  Future<void> updateParticipantPhone({
    required String campId,
    required String participantId,
    required String phone,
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

  Future<void> resetDemoData();
}
