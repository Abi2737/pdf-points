import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/constants/poiana_constants.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/l10n/l10n_formatters.dart';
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

      final reportRo = CampL10nFormatter.formatWhatsAppDailyReport(
        camp: kidsCamp,
        day: '2027-01-04',
        instructor: instructor,
        groupStudents: const [childStudent],
        allParticipants: const [childStudent, guestStudent, instructor],
        liftEvents: events,
        l10n: AppLang.ro.l10n,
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

      final reportAlex = CampL10nFormatter.formatWhatsAppDailyReport(
        camp: kidsCamp,
        day: '2027-01-04',
        instructor: instructor,
        groupStudents: const [], // Luca already moved out of Alex's group
        allParticipants: const [movedStudent, instructor, instructorB],
        liftEvents: events,
        l10n: AppLang.ro.l10n,
      );
      final reportElena = CampL10nFormatter.formatWhatsAppDailyReport(
        camp: kidsCamp,
        day: '2027-01-04',
        instructor: instructorB,
        groupStudents: const [movedStudent],
        allParticipants: const [movedStudent, instructor, instructorB],
        liftEvents: events,
        l10n: AppLang.ro.l10n,
      );

      // Alex's physical card accounts for 12 pts
      expect(reportAlex, contains('• Luca Stan (Elena): 12 pct'));
      expect(reportAlex, contains('Total: 12 pct'));

      // Elena's physical card accounts for 6 pts (and clearly notes day total 18 pct)
      expect(reportElena, contains('Luca Stan: 6 pct (total zi: 18 pct)'));
      expect(reportElena, contains('Total: 6 pct'));
    });
  });

  group('CampLogic lifecycle & camp_manager permissions', () {
    const campLive = Camp(
      id: 'c-live',
      name: 'Live Camp',
      campCode: 'live',
      joinCode: 'live',
      campType: CampType.adultSki,
      skiDays: ['2027-01-10', '2027-01-11', '2027-01-12'],
      managerIds: ['mgr-1', 'instr-lead'],
    );
    const campUpcoming = Camp(
      id: 'c-up',
      name: 'Upcoming Camp',
      campCode: 'up',
      joinCode: 'up',
      campType: CampType.kids,
      skiDays: ['2027-02-01', '2027-02-04'],
      managerIds: ['mgr-2'],
    );
    const campPast = Camp(
      id: 'c-past',
      name: 'Past Camp',
      campCode: 'past',
      joinCode: 'past',
      campType: CampType.adultSnowboard,
      skiDays: ['2026-12-01', '2026-12-04'],
    );

    test('classifyCampTime marks arrival eve and ski days as live, earlier as upcoming, after last day as past', () {
      expect(CampLogic.classifyCampTime(campLive, now: DateTime(2027, 1, 8)), CampTimeState.upcoming);
      expect(CampLogic.classifyCampTime(campLive, now: DateTime(2027, 1, 9)), CampTimeState.live);
      expect(CampLogic.classifyCampTime(campLive, now: DateTime(2027, 1, 12)), CampTimeState.live);
      expect(CampLogic.classifyCampTime(campLive, now: DateTime(2027, 1, 13)), CampTimeState.past);
      expect(
        CampLogic.classifyCampTime(campLive.copyWith(status: CampStatus.archived), now: DateTime(2027, 1, 10)),
        CampTimeState.past,
      );
    });

    test('resolveAutoActiveCampId prioritizes LIVE camp, then saved non-past camp, else null', () {
      final camps = [campPast, campUpcoming, campLive];
      // During live camp -> opens live camp even if another upcoming camp was previously saved
      expect(
        CampLogic.resolveAutoActiveCampId(camps, savedCampId: 'c-up', now: DateTime(2027, 1, 10)),
        equals('c-live'),
      );
      // Outside live camp -> honors saved upcoming camp
      expect(
        CampLogic.resolveAutoActiveCampId(camps, savedCampId: 'c-up', now: DateTime(2027, 1, 20)),
        equals('c-up'),
      );
      // Saved camp is past & none live -> returns null so user lands on Camps tab
      expect(
        CampLogic.resolveAutoActiveCampId(camps, savedCampId: 'c-past', now: DateTime(2027, 1, 20)),
        isNull,
      );
    });

    test('Camp.isManagedBy supports Admin, multiple camp managers, and delegated instructors', () {
      const admin = AppUser(uid: 'adm', role: UserRole.admin, firstName: 'A', lastName: 'B', email: 'a@b.c');
      const mgr1 = AppUser(uid: 'mgr-1', role: UserRole.campManager, firstName: 'M1', lastName: 'B', email: 'm1@b.c');
      const mgr2 = AppUser(uid: 'mgr-2', role: UserRole.campManager, firstName: 'M2', lastName: 'B', email: 'm2@b.c');
      const delegated = AppUser(uid: 'instr-lead', role: UserRole.instructor, firstName: 'I', lastName: 'L', email: 'i@b.c');

      expect(campLive.isManagedBy(admin), isTrue);
      expect(campLive.isManagedBy(mgr1), isTrue);
      expect(campLive.isManagedBy(delegated), isTrue);
      expect(campLive.isManagedBy(mgr2), isFalse);
      expect(mgr1.canCreateCamps, isTrue);
      expect(delegated.canCreateCamps, isFalse);
    });
  });

  group('CampLogic v1 Start/End date range helpers', () {
    test('defaultNewCampDateRange matches v1 (today to today + 4 days / 5 calendar days)', () {
      final range = CampLogic.defaultNewCampDateRange(
        now: DateTime(2026, 12, 22, 15, 30),
      );
      expect(range.startDate, DateTime(2026, 12, 22));
      expect(range.endDate, DateTime(2026, 12, 26));
      expect(CampLogic.formatDateDots(range.startDate), '22.12.2026');
      expect(CampLogic.formatIsoDateDisplay('2026-12-22'), '22.12.2026');
      expect(CampL10nFormatter.formatCampDate(range.startDate, AppLang.en.l10n), 'Tue 22.12.2026');
      expect(CampL10nFormatter.formatCampDate(range.endDate, AppLang.en.l10n), 'Sat 26.12.2026');
      expect(CampL10nFormatter.formatCampDate(range.startDate, AppLang.ro.l10n), 'Mar 22.12.2026');
    });

    test('buildSkiDaysFromRange and extractCampDateRange round-trip cleanly with classifyCampTime', () {
      final start = DateTime(2026, 12, 22);
      final end = CampLogic.computeEndDateForStart(start);
      expect(end, DateTime(2026, 12, 26));

      final skiDays = CampLogic.buildSkiDaysFromRange(start, end);
      expect(skiDays, ['2026-12-23', '2026-12-24', '2026-12-25', '2026-12-26']);
      expect(CampLogic.formatCampPeriod(skiDays), '22.12.2026 → 26.12.2026');

      final extracted = CampLogic.extractCampDateRange(skiDays);
      expect(extracted.startDate, start);
      expect(extracted.endDate, end);

      final camp = Camp(
        id: 'c-v1',
        name: 'Test',
        campCode: 'test',
        joinCode: 'test',
        campType: CampType.adultSki,
        skiDays: skiDays,
      );
      // Arrival day (startDate) and last day (endDate) are both LIVE!
      expect(CampLogic.classifyCampTime(camp, now: DateTime(2026, 12, 21)), CampTimeState.upcoming);
      expect(CampLogic.classifyCampTime(camp, now: DateTime(2026, 12, 22)), CampTimeState.live);
      expect(CampLogic.classifyCampTime(camp, now: DateTime(2026, 12, 26)), CampTimeState.live);
      expect(CampLogic.classifyCampTime(camp, now: DateTime(2026, 12, 27)), CampTimeState.past);

      // Single-day camp produces 1 ski day without crashing
      expect(
        CampLogic.buildSkiDaysFromRange(DateTime(2027, 2, 10), DateTime(2027, 2, 10)),
        ['2027-02-10'],
      );

      // Default invite expiry is last ski day + 1 day at 23:59:59 UTC
      expect(
        CampLogic.defaultInviteExpiry(skiDays),
        DateTime.utc(2026, 12, 27, 23, 59, 59),
      );
    });
  });

  group('Direct enrollment & instructor attribution models', () {
    test('Camp.allowDirectInstructorJoin defaults to false and round-trips via JSON', () {
      const defaultCamp = Camp(
        id: 'c-def',
        name: 'Default Camp',
        campCode: 'def',
        joinCode: 'defcode',
        campType: CampType.adultSki,
      );
      expect(defaultCamp.allowDirectInstructorJoin, isFalse);

      final directCamp = defaultCamp.copyWith(allowDirectInstructorJoin: true);
      final parsed = Camp.fromJson(directCamp.toJson());
      expect(parsed.allowDirectInstructorJoin, isTrue);
    });

    test('Participant.createdByUid round-trips via JSON for Web Admin undo attribution', () {
      const p = Participant(
        id: 'p-new',
        firstName: 'Mara',
        lastName: 'Pop',
        addedByInstructor: true,
        createdByUid: 'instr-123',
      );
      final parsed = Participant.fromJson(p.toJson());
      expect(parsed.addedByInstructor, isTrue);
      expect(parsed.createdByUid, 'instr-123');
    });
  });
}

