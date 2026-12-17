import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/constants/poiana_constants.dart';
import 'package:pdf_points/core/l10n/app_strings.dart';
import 'package:pdf_points/domain/logic/camp_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/lift_models.dart';

void main() {
  const kidsCamp = Camp(
    id: 'camp-copii',
    name: 'Copii 1 — Poiana Brașov',
    campCode: 'copii1',
    joinCode: 'pdfcopii',
    campType: CampType.kids,
    pricingCategory: PricingCategory.child,
    skiDays: ['2027-01-04', '2027-01-05'],
    lifts: kPoianaDefaultLifts,
  );

  const instructor = Participant(
    id: 'instr-alex',
    firstName: 'Alex',
    lastName: 'Munteanu',
    isInstructor: true,
    linkedUserId: 'instr-alex',
    currentGroupId: 'grp-1',
    currentGroupName: 'Alex',
  );

  const childStudent = Participant(
    id: 'p-1',
    firstName: 'Luca',
    lastName: 'Stan',
    currentGroupId: 'grp-1',
    currentGroupName: 'Alex',
  );

  const guestStudent = Participant(
    id: 'p-2',
    firstName: 'Teodor',
    lastName: 'Roșu',
    currentGroupId: 'grp-2',
    currentGroupName: 'Florin',
  );

  const adultCard = SkiCard(
    id: 'card-a1',
    serialNumber: '0403-5',
    cardType: PricingCategory.adult,
    assignedInstructorUid: 'instr-alex',
    pointsBeforeCamp: 0,
    pointsLoadedInCamp: 240,
  );

  const childCard = SkiCard(
    id: 'card-c1',
    serialNumber: '6090-8',
    cardType: PricingCategory.child,
    assignedInstructorUid: 'instr-alex',
    pointsBeforeCamp: 0,
    pointsLoadedInCamp: 80,
  );

  group('CampLogic.computeCardBalances', () {
    test('tracks A and C cards separately, ignores deleted and direct RON lifts, and flags low balance', () {
      final events = [
        const LiftEvent(
          id: 'e1',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:00:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          liftId: 'bradul-d',
          liftName: 'Bradul (D)',
          locationName: kPoianaBrasovLocation,
          points: 66,
          cardId: 'card-c1',
          cardType: PricingCategory.child,
          createdAt: '2027-01-04T09:00:00Z',
        ),
        const LiftEvent(
          id: 'e2-deleted',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:05:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          liftId: 'bradul-d',
          liftName: 'Bradul (D)',
          locationName: kPoianaBrasovLocation,
          points: 20,
          cardId: 'card-c1',
          cardType: PricingCategory.child,
          deleted: true,
          createdAt: '2027-01-04T09:05:00Z',
        ),
        const LiftEvent(
          id: 'e3-instr',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:00:00Z',
          personId: 'instr-alex',
          personIsInstructor: true,
          recordedByUid: 'instr-alex',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 36,
          cardId: 'card-a1',
          cardType: PricingCategory.adult,
          createdAt: '2027-01-04T09:00:00Z',
        ),
      ];

      final balances = CampLogic.computeCardBalances(
        cards: const [adultCard, childCard],
        liftEvents: events,
      );

      final adultBal = balances.firstWhere((b) => b.card.id == 'card-a1');
      final childBal = balances.firstWhere((b) => b.card.id == 'card-c1');

      expect(adultBal.pointsUsedTracked, 36);
      expect(adultBal.estimatedRemaining, 204);
      expect(adultBal.isLow, isFalse);

      expect(childBal.pointsUsedTracked, 66);
      expect(childBal.estimatedRemaining, 14);
      expect(childBal.isLow, isTrue);
    });
  });

  group('CampLogic.resolveCardForPerson', () {
    test('automatically assigns Adult card to instructor and Child card to child student, supporting override', () {
      final balances = CampLogic.computeCardBalances(
        cards: const [adultCard, childCard],
        liftEvents: const [],
      );

      final instrRes = CampLogic.resolveCardForPerson(
        person: instructor,
        camp: kidsCamp,
        instructorCards: balances,
        allCampCards: const [adultCard, childCard],
      );
      expect(instrRes.cardId, 'card-a1');
      expect(instrRes.cardType, PricingCategory.adult);

      final childRes = CampLogic.resolveCardForPerson(
        person: childStudent,
        camp: kidsCamp,
        instructorCards: balances,
        allCampCards: const [adultCard, childCard],
      );
      expect(childRes.cardId, 'card-c1');
      expect(childRes.cardType, PricingCategory.child);

      final overrideRes = CampLogic.resolveCardForPerson(
        person: childStudent,
        camp: kidsCamp,
        instructorCards: balances,
        allCampCards: const [adultCard, childCard],
        explicitCardOverrideId: 'card-a1',
      );
      expect(overrideRes.cardId, 'card-a1');
      expect(overrideRes.cardType, PricingCategory.adult);
    });
  });

  group('CampLogic.findRecentDuplicateNames', () {
    test('detects identical lift within 3 minutes and ignores older or deleted lifts', () {
      final now = DateTime.utc(2027, 1, 4, 10, 2, 0);
      final events = [
        const LiftEvent(
          id: 'e-recent',
          day: '2027-01-04',
          timestamp: '2027-01-04T10:00:30Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 6,
          createdAt: '2027-01-04T10:00:30Z',
        ),
        const LiftEvent(
          id: 'e-old',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:50:00Z',
          personId: 'p-2',
          recordedByUid: 'instr-alex',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 6,
          createdAt: '2027-01-04T09:50:00Z',
        ),
      ];

      final dups = CampLogic.findRecentDuplicateNames(
        existingEvents: events,
        allParticipants: const [childStudent, guestStudent, instructor],
        candidatePersonIds: const ['p-1', 'p-2'],
        liftName: 'Postăvarul Express (C)',
        now: now,
      );

      expect(dups, equals(['Luca Stan']));
    });
  });

  group('CampLogic.formatWhatsAppDailyReport', () {
    test('includes group students, instructor, Guest Lifts, and Ski Touring RON + paid directly', () {
      final events = [
        const LiftEvent(
          id: 'e1',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:30:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 12,
          createdAt: '2027-01-04T09:30:00Z',
        ),
        const LiftEvent(
          id: 'e2-ron',
          day: '2027-01-04',
          timestamp: '2027-01-04T11:00:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          pricingMode: LiftPricingMode.directRon,
          liftId: 'sinaia',
          liftName: 'Telegondola Sinaia',
          locationName: 'Sinaia',
          directCostRon: 85,
          paidDirectlyByParticipant: false,
          createdAt: '2027-01-04T11:00:00Z',
        ),
        const LiftEvent(
          id: 'e3-ron-direct',
          day: '2027-01-04',
          timestamp: '2027-01-04T12:00:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          pricingMode: LiftPricingMode.directRon,
          liftId: 'balea',
          liftName: 'Telecabina Bâlea',
          locationName: 'Bâlea',
          directCostRon: 120,
          paidDirectlyByParticipant: true,
          createdAt: '2027-01-04T12:00:00Z',
        ),
        const LiftEvent(
          id: 'e4-instr',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:30:00Z',
          personId: 'instr-alex',
          personIsInstructor: true,
          recordedByUid: 'instr-alex',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 12,
          createdAt: '2027-01-04T09:30:00Z',
        ),
        const LiftEvent(
          id: 'e5-guest',
          day: '2027-01-04',
          timestamp: '2027-01-04T10:30:00Z',
          personId: 'p-2',
          recordedByUid: 'instr-alex',
          isGuestLift: true,
          liftId: 'ruia-j',
          liftName: 'Ruia (J)',
          locationName: kPoianaBrasovLocation,
          points: 4,
          createdAt: '2027-01-04T10:30:00Z',
        ),
      ];

      final reportRo = CampLogic.formatWhatsAppDailyReport(
        camp: kidsCamp,
        day: '2027-01-04',
        instructor: instructor,
        groupStudents: const [childStudent],
        allParticipants: const [childStudent, guestStudent, instructor],
        liftEvents: events,
        lang: AppLang.ro,
      );

      expect(reportRo, contains('Luca Stan: 12 pct (+85 RON, 120 RON plătit direct)'));
      expect(reportRo, contains('Alex Munteanu (Instructor): 12 pct'));
      expect(reportRo, contains('Alți participanți / mutați (pe cartela mea):'));
      expect(reportRo, contains('• Teodor Roșu (Florin): 4 pct'));
      expect(reportRo, contains('Total: 28 pct'));
    });

    test('reconciles mid-day group transfer across two instructors without double-counting physical cards', () {
      const instructorB = Participant(
        id: 'instr-elena',
        firstName: 'Elena',
        lastName: 'Radu',
        isInstructor: true,
        linkedUserId: 'instr-elena',
        currentGroupId: 'grp-2',
        currentGroupName: 'Elena',
      );
      // Student moved to Elena's group at lunch
      const movedStudent = Participant(
        id: 'p-1',
        firstName: 'Luca',
        lastName: 'Stan',
        currentGroupId: 'grp-2',
        currentGroupName: 'Elena',
      );

      final events = [
        // Morning with Alex: 12 pts
        const LiftEvent(
          id: 'e-am',
          day: '2027-01-04',
          timestamp: '2027-01-04T09:30:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-alex',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 12,
          createdAt: '2027-01-04T09:30:00Z',
        ),
        // Afternoon with Elena: 6 pts
        const LiftEvent(
          id: 'e-pm',
          day: '2027-01-04',
          timestamp: '2027-01-04T14:00:00Z',
          personId: 'p-1',
          recordedByUid: 'instr-elena',
          liftId: 'postavaru-express-c',
          liftName: 'Postăvarul Express (C)',
          locationName: kPoianaBrasovLocation,
          points: 6,
          createdAt: '2027-01-04T14:00:00Z',
        ),
      ];

      final reportAlex = CampLogic.formatWhatsAppDailyReport(
        camp: kidsCamp,
        day: '2027-01-04',
        instructor: instructor,
        groupStudents: const [], // Luca already moved out of Alex's group
        allParticipants: const [movedStudent, instructor, instructorB],
        liftEvents: events,
        lang: AppLang.ro,
      );
      final reportElena = CampLogic.formatWhatsAppDailyReport(
        camp: kidsCamp,
        day: '2027-01-04',
        instructor: instructorB,
        groupStudents: const [movedStudent],
        allParticipants: const [movedStudent, instructor, instructorB],
        liftEvents: events,
        lang: AppLang.ro,
      );

      // Alex's physical card accounts for 12 pts
      expect(reportAlex, contains('• Luca Stan (Elena): 12 pct'));
      expect(reportAlex, contains('Total: 12 pct'));

      // Elena's physical card accounts for 6 pts (and clearly notes day total 18 pct)
      expect(reportElena, contains('Luca Stan: 6 pct (total zi: 18 pct)'));
      expect(reportElena, contains('Total: 6 pct'));
    });
  });
}
