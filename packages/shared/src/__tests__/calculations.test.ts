import { describe, expect, it } from 'vitest';
import {
  calculateCampFinancialReport,
  excelRoundUp,
  findDuplicateLiftEvents,
  resolvePricing,
} from '../calculations.js';
import { DEFAULT_PRICING_2024, POIANA_BRASOV_LOCATION_NAME } from '../constants.js';
import type {
  CampExpense,
  CardTransaction,
  LiftEvent,
  Participant,
  Payment,
  SkiCard,
} from '../types.js';

describe('excelRoundUp', () => {
  it('avoids floating point over-rounding on exact multiples', () => {
    expect(excelRoundUp(10 * 4.2, 0)).toBe(42);
    expect(excelRoundUp(20 * 2.6, 0)).toBe(52);
    expect(excelRoundUp(100 * 4.2, 0)).toBe(420);
  });

  it('rounds fractional results up to match Excel ROUNDUP', () => {
    // 112 pts * 4.2 = 470.4 -> 471 (matches OSCEB row 4)
    expect(excelRoundUp(112 * 4.2, 0)).toBe(471);
    // 34 pts * 2.6 = 88.4 -> 89
    expect(excelRoundUp(34 * 2.6, 0)).toBe(89);
    expect(excelRoundUp(4.2, 1)).toBe(4.2);
    expect(excelRoundUp(2.8333333, 1)).toBe(2.9);
  });
});

describe('resolvePricing', () => {
  it('computes 20% reduced card prices and real point prices accurately', () => {
    const p = resolvePricing(DEFAULT_PRICING_2024);
    expect(p.discountedCardPriceAdult).toBe(680);
    expect(p.discountedCardPriceChild).toBe(368);
    expect(p.realPointPriceAdult).toBeCloseTo(680 / 240, 10);
    expect(p.realPointPriceChild).toBeCloseTo(368 / 240, 10);
    expect(p.fixedPointPriceAdultRounded).toBe(4.2);
    expect(p.fixedPointPriceChildRounded).toBe(2.6);
  });
});

describe('calculateCampFinancialReport', () => {
  const skiDays = ['2027-01-04', '2027-01-05', '2027-01-06', '2027-01-07'];

  it('calculates Kids camp with separate Adult instructor cards & Child participant cards', () => {
    const participants: Participant[] = [
      {
        id: 'p1',
        sortOrder: 1,
        firstName: 'Copil',
        lastName: 'Unu',
        isInstructor: false,
        deposit: 150,
        settlementStatus: 'unsettled',
      },
      {
        id: 'i1',
        sortOrder: 1001,
        firstName: 'Instructor',
        lastName: 'Unu',
        isInstructor: true,
        deposit: 0,
        settlementStatus: 'settled',
      },
    ];

    const liftEvents: LiftEvent[] = [
      {
        id: 'e1',
        day: '2027-01-04',
        timestamp: '2027-01-04T10:00:00Z',
        personId: 'p1',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'postavaru-express-c',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 34,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        cardId: 'card-c1',
        cardType: 'C',
        source: 'mobile_instructor',
        createdAt: '2027-01-04T10:00:00Z',
      },
      {
        id: 'e2',
        day: '2027-01-04',
        timestamp: '2027-01-04T10:00:00Z',
        personId: 'i1',
        personIsInstructor: true,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'postavaru-express-c',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 40,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        cardId: 'card-a1',
        cardType: 'A',
        source: 'mobile_instructor',
        createdAt: '2027-01-04T10:00:00Z',
      },
    ];

    const payments: Payment[] = [
      {
        id: 'pay1',
        participantId: 'p1',
        day: '2027-01-07',
        amountRon: -61, // refund: 150 - 89 = 61
        kind: 'refund',
        method: 'cash',
        createdByUid: 'admin',
        createdAt: '2027-01-07T18:00:00Z',
      },
    ];

    const cards: SkiCard[] = [
      {
        id: 'card-a1',
        serialNumber: '1640-1',
        cardType: 'A',
        assignedInstructorName: 'Instructor Unu',
        pointsBeforeCamp: 0,
        pointsLoadedInCamp: 240,
        pointsAfterCampReal: 198, // -2 missing vs 200 expected
        status: 'active',
      },
      {
        id: 'card-c1',
        serialNumber: '3377-2',
        cardType: 'C',
        assignedInstructorName: 'Instructor Unu',
        pointsBeforeCamp: 0,
        pointsLoadedInCamp: 240,
        pointsAfterCampReal: 208, // +2 excess vs 206 expected
        status: 'active',
      },
    ];

    const cardTransactions: CardTransaction[] = [
      {
        id: 'tx1',
        kind: 'introduced',
        cardType: 'A',
        date: '2027-01-04',
        cardCount: 1,
        pointsPerCard: 240,
        totalPoints: 240,
        costRon: 0,
      },
      {
        id: 'tx2',
        kind: 'introduced',
        cardType: 'C',
        date: '2027-01-04',
        cardCount: 1,
        pointsPerCard: 240,
        totalPoints: 240,
        costRon: 0,
      },
    ];

    const expenses: CampExpense[] = [
      {
        id: 'exp1',
        kind: 'other',
        date: '2027-01-04',
        reason: 'Parcare',
        amountRon: 180,
      },
    ];

    const report = calculateCampFinancialReport({
      camp: {
        pricingCategory: 'C',
        pricing: DEFAULT_PRICING_2024,
        skiDays,
        cashier: { openingBalance: 0, realCashCounted: -91 },
      },
      participants,
      liftEvents,
      payments,
      cards,
      cardTransactions,
      expenses,
    });

    // Participant: 34 pts * 2.6 = 88.4 -> 89 RON. Deposit 150 - refund 61 = 89 -> balance 0!
    expect(report.participants[0].totalRon).toBe(89);
    expect(report.participants[0].balanceRon).toBe(0);
    // Instructor points always go into Adult Points Control
    expect(report.pointsControl.adult.pointsUsed).toBe(40);
    expect(report.pointsControl.adult.calculatedRestPoints).toBe(200);
    expect(report.pointsControl.adult.excessOrMissingPoints).toBe(-2);
    // Child points go into Child Points Control
    expect(report.pointsControl.child.pointsUsed).toBe(34);
    expect(report.pointsControl.child.calculatedRestPoints).toBe(206);
    expect(report.pointsControl.child.excessOrMissingPoints).toBe(2);
    // Per-card reconciliation
    expect(report.cardReconciliations[0].estimatedRemaining).toBe(200);
    expect(report.cardReconciliations[0].differenceVsReal).toBe(-2);
    expect(report.cardReconciliations[1].estimatedRemaining).toBe(206);
    expect(report.cardReconciliations[1].differenceVsReal).toBe(2);
    // Value of excess/missing: -2 * (680/240) + 2 * (368/240) = -2.6 RON
    expect(report.moneyBalance.valueExcessOrMissingPointsRon).toBeCloseTo(-2.6, 5);
  });

  it('handles Ski Touring hybrid lifts (points + direct RON billed + paid directly by participant)', () => {
    const participants: Participant[] = [
      {
        id: 'p1',
        sortOrder: 1,
        firstName: 'Turist',
        lastName: 'Unu',
        isInstructor: false,
        deposit: 200,
        settlementStatus: 'unsettled',
      },
    ];

    const liftEvents: LiftEvent[] = [
      {
        id: 'l1',
        day: '2027-01-04',
        timestamp: '2027-01-04T09:00:00Z',
        personId: 'p1',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'postavaru-express-c',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 6,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        source: 'mobile_instructor',
        createdAt: '2027-01-04T09:00:00Z',
      },
      {
        id: 'l2',
        day: '2027-01-05',
        timestamp: '2027-01-05T09:00:00Z',
        personId: 'p1',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'direct_ron',
        liftId: 'sinaia-gondola',
        liftName: 'Telegondola Sinaia',
        liftType: 'gondola',
        locationName: 'Sinaia',
        points: 0,
        directCostRon: 75,
        paidDirectlyByParticipant: false, // Paid by camp/instructor -> added to settlement!
        source: 'mobile_instructor',
        createdAt: '2027-01-05T09:00:00Z',
      },
      {
        id: 'l3',
        day: '2027-01-06',
        timestamp: '2027-01-06T09:00:00Z',
        personId: 'p1',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'direct_ron',
        liftId: 'balea-telecabina',
        liftName: 'Telecabina Bâlea',
        liftType: 'cable_car',
        locationName: 'Bâlea Lac',
        points: 0,
        directCostRon: 120,
        paidDirectlyByParticipant: true, // Participant paid on site -> excluded from settlement!
        source: 'mobile_instructor',
        createdAt: '2027-01-06T09:00:00Z',
      },
    ];

    const report = calculateCampFinancialReport({
      camp: {
        pricingCategory: 'A',
        pricing: DEFAULT_PRICING_2024,
        skiDays,
        cashier: { openingBalance: 0, realCashCounted: null },
      },
      participants,
      liftEvents,
      payments: [],
      cards: [],
      cardTransactions: [],
      expenses: [],
    });

    // 6 * 4.2 = 25.2 -> 26 RON + 75 RON billed direct = 101 RON (120 RON paid directly excluded)
    expect(report.participants[0].pointsCostRon).toBe(26);
    expect(report.participants[0].directCostRon).toBe(75);
    expect(report.participants[0].paidDirectlyRon).toBe(120);
    expect(report.participants[0].totalRon).toBe(101);
    expect(report.participants[0].balanceRon).toBe(99);
  });

  it('supports mixed pricing categories (e.g. a Child in an Adolescents/Adult camp)', () => {
    const participants: Participant[] = [
      {
        id: 'p-adult',
        sortOrder: 1,
        firstName: 'Adolescent',
        lastName: 'Mare',
        isInstructor: false,
        deposit: 100,
        settlementStatus: 'unsettled',
      },
      {
        id: 'p-child',
        sortOrder: 2,
        firstName: 'Adolescent',
        lastName: 'Mic',
        pricingCategoryOverride: 'C',
        isInstructor: false,
        deposit: 100,
        settlementStatus: 'unsettled',
      },
    ];

    const liftEvents: LiftEvent[] = [
      {
        id: 'e1',
        day: '2027-01-04',
        timestamp: '2027-01-04T10:00:00Z',
        personId: 'p-adult',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'gondola',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 10,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        source: 'mobile_instructor',
        createdAt: '2027-01-04T10:00:00Z',
      },
      {
        id: 'e2',
        day: '2027-01-04',
        timestamp: '2027-01-04T10:00:00Z',
        personId: 'p-child',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'gondola',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 10,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        source: 'mobile_instructor',
        createdAt: '2027-01-04T10:00:00Z',
      },
    ];

    const report = calculateCampFinancialReport({
      camp: {
        pricingCategory: 'A',
        pricing: DEFAULT_PRICING_2024,
        skiDays,
        cashier: { openingBalance: 0, realCashCounted: null },
      },
      participants,
      liftEvents,
      payments: [],
      cards: [],
      cardTransactions: [],
      expenses: [],
    });

    expect(report.participants[0].totalRon).toBe(42);
    expect(report.participants[1].totalRon).toBe(26);
    expect(report.totals.participantPointsAdult).toBe(10);
    expect(report.totals.participantPointsChild).toBe(10);
  });

  it('separates Cash vs Card/Revolut payments in Cashier closing balance', () => {
    const participants: Participant[] = [
      {
        id: 'p1',
        sortOrder: 1,
        firstName: 'Ion',
        lastName: 'Test',
        isInstructor: false,
        deposit: 100, // cash deposit
        settlementStatus: 'settled',
      },
    ];
    const payments: Payment[] = [
      {
        id: 'pay-revolut',
        participantId: 'p1',
        day: '2027-01-07',
        amountRon: 150,
        kind: 'checkout_settlement',
        method: 'revolut',
        createdByUid: 'admin',
        createdAt: '2027-01-07T19:00:00Z',
      },
    ];

    const report = calculateCampFinancialReport({
      camp: {
        pricingCategory: 'A',
        pricing: DEFAULT_PRICING_2024,
        skiDays,
        cashier: { openingBalance: 50, realCashCounted: 150 },
      },
      participants,
      liftEvents: [],
      payments,
      cards: [],
      cardTransactions: [],
      expenses: [],
    });

    expect(report.cashier.collectedTotalRon).toBe(250);
    expect(report.cashier.collectedCashRon).toBe(100);
    expect(report.cashier.collectedNonCashRon).toBe(150);
    expect(report.cashier.cashClosingBalance).toBe(150); // 50 opening + 100 cash
    expect(report.cashier.cashDifference).toBe(0);
  });

  it('supports real_adult staff pricing, participant adjustments (-25 RON), and check-out donations', () => {
    const participants: Participant[] = [
      {
        id: 'p-staff',
        sortOrder: 1,
        firstName: 'Staff',
        lastName: 'FreeSki',
        pricingTierOverride: 'real_adult', // matches Adulti 4 row 4: 122 * 2.9 = 353.8 -> 354 RON
        isInstructor: false,
        deposit: 354,
        settlementStatus: 'settled',
      },
      {
        id: 'p-donate',
        sortOrder: 2,
        firstName: 'Donor',
        lastName: 'Test',
        isInstructor: false,
        deposit: 150,
        donationRon: 87, // 15 pts * 4.2 = 63 RON, leaves +87 RON as donation -> balance 0, cash stays 150!
        settlementStatus: 'settled',
      },
      {
        id: 'p-adj',
        sortOrder: 3,
        firstName: 'Casca',
        lastName: 'Test',
        isInstructor: false,
        deposit: 300,
        adjustments: [
          { id: 'adj1', amountRon: -25, reason: 'Cască plătită și neluată', createdAt: '2027-01-07T00:00:00Z' },
        ],
        settlementStatus: 'unsettled',
      },
    ];

    const liftEvents: LiftEvent[] = [
      {
        id: 'e1', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z',
        personId: 'p-staff', personIsInstructor: false, recordedByUid: 'i1', isGuestLift: false,
        pricingMode: 'points', liftId: 'g', liftName: 'Gondola', liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME, points: 122, directCostRon: 0,
        paidDirectlyByParticipant: false, source: 'mobile_instructor', createdAt: '2027-01-04T10:00:00Z',
      },
      {
        id: 'e2', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z',
        personId: 'p-donate', personIsInstructor: false, recordedByUid: 'i1', isGuestLift: false,
        pricingMode: 'points', liftId: 'g', liftName: 'Gondola', liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME, points: 15, directCostRon: 0,
        paidDirectlyByParticipant: false, source: 'mobile_instructor', createdAt: '2027-01-04T10:00:00Z',
      },
      {
        id: 'e3', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z',
        personId: 'p-adj', personIsInstructor: false, recordedByUid: 'i1', isGuestLift: false,
        pricingMode: 'points', liftId: 'g', liftName: 'Gondola', liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME, points: 85, directCostRon: 0,
        paidDirectlyByParticipant: false, source: 'mobile_instructor', createdAt: '2027-01-04T10:00:00Z',
      },
    ];

    const report = calculateCampFinancialReport({
      camp: {
        pricingCategory: 'A',
        pricing: DEFAULT_PRICING_2024,
        skiDays,
        cashier: { openingBalance: 0, realCashCounted: 804 },
      },
      participants,
      liftEvents,
      payments: [],
      cards: [],
      cardTransactions: [],
      expenses: [],
    });

    expect(report.participants[0].totalRon).toBe(354);
    expect(report.participants[0].balanceRon).toBe(0);

    expect(report.participants[1].totalRon).toBe(63);
    expect(report.participants[1].donationRon).toBe(87);
    expect(report.participants[1].balanceRon).toBe(0);
    expect(report.totals.totalDonationsRon).toBe(87);

    // 85 * 4.2 = 357 - 25 adjustment = 332 RON -> deposit 300 -> owes 32 RON
    expect(report.participants[2].adjustmentsRon).toBe(-25);
    expect(report.participants[2].totalRon).toBe(332);
    expect(report.participants[2].balanceRon).toBe(-32);

    // Cash collected includes full 150 deposit from donor (354 + 150 + 300 = 804) -> diff 0!
    expect(report.cashier.collectedCashRon).toBe(804);
    expect(report.cashier.cashDifference).toBe(0);
  });
});

describe('findDuplicateLiftEvents', () => {
  it('detects accidental duplicate lifts within 3 minutes and ignores older ones', () => {
    const base: Omit<LiftEvent, 'id' | 'timestamp'> = {
      day: '2027-01-05',
      personId: 'p1',
      personIsInstructor: false,
      recordedByUid: 'i1',
      isGuestLift: false,
      pricingMode: 'points',
      liftId: 'postavaru-express-c',
      liftName: 'Postăvarul Express (C)',
      liftType: 'gondola',
      locationName: POIANA_BRASOV_LOCATION_NAME,
      points: 6,
      directCostRon: 0,
      paidDirectlyByParticipant: false,
      source: 'mobile_instructor',
      createdAt: '2027-01-05T10:00:00Z',
    };

    const events: LiftEvent[] = [
      { ...base, id: 'e1', timestamp: '2027-01-05T10:00:00Z' },
      { ...base, id: 'e2', timestamp: '2027-01-05T10:01:45Z', recordedByUid: 'i2' }, // 1m45s -> DUPLICATE!
      { ...base, id: 'e3', timestamp: '2027-01-05T10:25:00Z' }, // 23m later -> OK
    ];

    const dups = findDuplicateLiftEvents(events);
    expect(dups).toHaveLength(1);
    expect(dups[0].originalEventId).toBe('e1');
    expect(dups[0].duplicateEventId).toBe('e2');
  });
});
