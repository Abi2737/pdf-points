import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/logic/gpx_analyzer.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';

const _uuid = Uuid();

/// Logs a GPX-detected missed lift for the current instructor's active group
/// in 1 tap using the exact card resolution & daily tariff rules of Poiana Brașov.
Future<int> quickAddGpxMissedLiftForGroup({
  required WidgetRef ref,
  required DetectedGpxLift detectedLift,
}) async {
  final bundle = ref.read(activeCampBundleProvider).valueOrNull;
  final user = ref.read(currentUserProvider).valueOrNull;
  if (bundle == null || user == null || bundle.camp.isLocked) return 0;

  final myGroup = bundle.groups
      .where((g) => g.instructorUid == user.uid)
      .firstOrNull;
  final instructor = bundle.participants
      .where(
        (p) => p.isInstructor && (p.linkedUserId == user.uid || p.id == user.uid),
      )
      .firstOrNull;

  final members = <Participant>[
    if (instructor != null) instructor,
    if (myGroup != null)
      ...bundle.participants.where(
        (p) => !p.isInstructor && p.currentGroupId == myGroup.id,
      ),
  ];
  if (members.isEmpty) return 0;

  final poianaLifts = ref.read(poianaLiftsStatusProvider);
  final liftDef = poianaLifts
          .where((l) => l.id == detectedLift.liftId)
          .firstOrNull ??
      kPoianaDefaultLifts.firstWhere(
        (l) => l.id == detectedLift.liftId,
        orElse: () => kPoianaDefaultLifts.first,
      );

  final day = ref.read(effectiveSkiDayProvider);
  final allCardBalances = CampLogic.computeCardBalances(
    cards: bundle.cards,
    liftEvents: bundle.liftEvents,
  );
  final instructorCards = allCardBalances
      .where(
        (c) =>
            c.card.assignedInstructorUid == user.uid ||
            (instructor != null &&
                c.card.assignedInstructorUid == instructor.id),
      )
      .toList();

  final tsIso = detectedLift.startedAt.toUtc().toIso8601String();
  final nowIso = DateTime.now().toUtc().toIso8601String();
  final events = <LiftEvent>[];

  for (final person in members) {
    final resolved = CampLogic.resolveCardForPerson(
      person: person,
      camp: bundle.camp,
      instructorCards: instructorCards,
      allCampCards: bundle.cards,
    );
    events.add(
      LiftEvent(
        id: 'ev-${_uuid.v4().substring(0, 10)}',
        day: day,
        timestamp: tsIso,
        personId: person.id,
        personIsInstructor: person.isInstructor,
        personGroupIdAtTime: person.currentGroupId,
        recordedByUid: user.uid,
        isGuestLift: false,
        pricingMode: LiftPricingMode.points,
        liftId: liftDef.id,
        liftName: liftDef.name,
        liftType: liftDef.type,
        locationName: liftDef.locationName,
        points: liftDef.defaultPoints,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        cardId: resolved.cardId,
        cardType: resolved.cardType,
        source: LiftEventSource.mobileInstructor,
        createdAt: nowIso,
      ),
    );
  }

  await ref.read(groupLiftRepositoryProvider).addLiftEvents(
        campId: bundle.camp.id,
        events: events,
        actorName: user.fullName,
      );
  return events.length;
}
