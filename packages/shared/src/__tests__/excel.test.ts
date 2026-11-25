import { describe, expect, it } from 'vitest';
import { calculateCampFinancialReport } from '../calculations.js';
import { DEFAULT_PRICING_2024, POIANA_BRASOV_DEFAULT_LIFTS, POIANA_BRASOV_LOCATION_NAME } from '../constants.js';
import { exportCampToExcelBuffer, importCampFromExcel } from '../excel.js';
import type { Camp, LiftEvent, Participant, Payment } from '../types.js';

describe('Excel round-trip export -> import', () => {
  it('exports a camp with formulas and re-imports participants, instructors, points, deposits, and pricing', async () => {
    const camp: Camp = {
      id: 'camp-test-1',
      name: 'Adulti Test - 2027',
      campCode: 'adulti-test-2027',
      joinCode: 'pdfiarna',
      campType: 'adult_ski',
      pricingCategory: 'A',
      locationMode: 'poiana_brasov',
      skiDays: ['2027-01-10', '2027-01-11', '2027-01-12', '2027-01-13'],
      status: 'active',
      pricing: DEFAULT_PRICING_2024,
      lifts: POIANA_BRASOV_DEFAULT_LIFTS,
      cashier: { openingBalance: 200, realCashCounted: 671 },
      instructorIds: ['i1'],
      createdAt: '2027-01-01T00:00:00Z',
      updatedAt: '2027-01-01T00:00:00Z',
    };

    const participants: Participant[] = [
      {
        id: 'p1',
        sortOrder: 1,
        firstName: 'Andrei',
        lastName: 'Demo',
        currentGroupName: 'Grupa 1',
        isInstructor: false,
        deposit: 300,
        settlementStatus: 'settled',
        comment: 'Avansat',
      },
      {
        id: 'i1',
        sortOrder: 1001,
        firstName: 'Mihai',
        lastName: 'Instructor',
        isInstructor: true,
        deposit: 0,
        settlementStatus: 'settled',
      },
    ];

    const liftEvents: LiftEvent[] = [
      {
        id: 'e1',
        day: '2027-01-10',
        timestamp: '2027-01-10T10:00:00Z',
        personId: 'p1',
        personIsInstructor: false,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'postavaru-express-c',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 112,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        source: 'mobile_instructor',
        createdAt: '2027-01-10T10:00:00Z',
      },
      {
        id: 'e2',
        day: '2027-01-10',
        timestamp: '2027-01-10T10:00:00Z',
        personId: 'i1',
        personIsInstructor: true,
        recordedByUid: 'i1',
        isGuestLift: false,
        pricingMode: 'points',
        liftId: 'postavaru-express-c',
        liftName: 'Postăvarul Express (C)',
        liftType: 'gondola',
        locationName: POIANA_BRASOV_LOCATION_NAME,
        points: 50,
        directCostRon: 0,
        paidDirectlyByParticipant: false,
        source: 'mobile_instructor',
        createdAt: '2027-01-10T10:00:00Z',
      },
    ];

    const payments: Payment[] = [
      {
        id: 'pay1',
        participantId: 'p1',
        day: '2027-01-13',
        amountRon: 171,
        kind: 'checkout_settlement',
        method: 'cash',
        createdByUid: 'admin',
        createdAt: '2027-01-13T18:00:00Z',
      },
    ];

    const buffer = await exportCampToExcelBuffer({
      camp,
      participants,
      liftEvents,
      payments,
      cards: [],
      cardTransactions: [],
      expenses: [],
    });

    expect(buffer.byteLength).toBeGreaterThan(5000);

    const imported = await importCampFromExcel(buffer);
    expect(imported.campName).toBe('Adulti Test - 2027');
    expect(imported.pricingCategory).toBe('A');
    expect(imported.skiDays).toEqual(camp.skiDays);

    const nonInstr = imported.participants.filter((p) => !p.isInstructor);
    const instrs = imported.participants.filter((p) => p.isInstructor);
    expect(nonInstr).toHaveLength(1);
    expect(instrs).toHaveLength(1);
    expect(nonInstr[0].deposit).toBe(300);

    const report = calculateCampFinancialReport({
      camp: {
        pricingCategory: imported.pricingCategory,
        pricing: imported.pricing,
        skiDays: imported.skiDays,
        cashier: imported.cashier,
      },
      participants: imported.participants,
      liftEvents: imported.liftEvents,
      payments: imported.payments,
      cards: imported.cards,
      cardTransactions: imported.cardTransactions,
      expenses: imported.expenses,
    });

    expect(report.totals.participantPointsAdult).toBe(112);
    expect(report.totals.instructorPoints).toBe(50);
    expect(report.totals.totalBilledRon).toBe(471);
    expect(report.totals.totalCollectedRon).toBe(471);
    expect(report.totals.totalBalanceRon).toBe(0);
  });
});
