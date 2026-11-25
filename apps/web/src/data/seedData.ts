import {
  DEFAULT_PRICING_2024,
  DEFAULT_SEASON_CATALOG,
  POIANA_BRASOV_DEFAULT_LIFTS,
  POIANA_BRASOV_LOCATION_NAME,
} from '@pdf-points/shared';
import type { SeasonCatalog } from '@pdf-points/shared';
import type { CampBundle } from './repository';

export function createInitialSeedData(): {
  seasons: SeasonCatalog[];
  camps: Record<string, CampBundle>;
} {
  const now = new Date().toISOString();

  // 1. Tabără Ski Adulți — Poiana Brașov
  const adultCampId = 'camp-adulti-2027';
  const adultDays = ['2027-01-14', '2027-01-15', '2027-01-16', '2027-01-17'];

  const adultBundle: CampBundle = {
    camp: {
      id: adultCampId,
      name: 'Schi Adulți 1 — Poiana Brașov',
      campCode: 'adulti1-2027',
      joinCode: 'pdfiarna',
      campType: 'adult_ski',
      pricingCategory: 'A',
      locationMode: 'poiana_brasov',
      skiDays: adultDays,
      status: 'active',
      pricing: { ...DEFAULT_PRICING_2024 },
      lifts: [...POIANA_BRASOV_DEFAULT_LIFTS],
      cashier: { openingBalance: 440, realCashCounted: 1620, notes: 'Verificat seară ziua 4' },
      instructorIds: ['instr-alex', 'instr-elena'],
      createdAt: now,
      updatedAt: now,
    },
    groups: [
      { id: 'grp-alex', name: 'Grupa Alex (Avansați)', instructorUid: 'instr-alex', instructorName: 'Alex Munteanu', discipline: 'ski', colorHex: '#2b5454', createdAt: now },
      { id: 'grp-elena', name: 'Grupa Elena (Intermediari)', instructorUid: 'instr-elena', instructorName: 'Elena Radu', discipline: 'ski', colorHex: '#1d5b8a', createdAt: now },
    ],
    participants: [
      { id: 'p-a1', sortOrder: 1, firstName: 'Andrei', lastName: 'Popescu', phone: '0722111222', email: 'andrei.p@example.com', emailNormalized: 'andrei.p@example.com', level: 'advanced', currentGroupId: 'grp-alex', currentGroupName: 'Alex', isInstructor: false, deposit: 400, settlementStatus: 'unsettled', comment: '' },
      { id: 'p-a2', sortOrder: 2, firstName: 'Maria', lastName: 'Ionescu', phone: '0722333444', email: 'maria.i@example.com', emailNormalized: 'maria.i@example.com', level: 'advanced', currentGroupId: 'grp-alex', currentGroupName: 'Alex', isInstructor: false, deposit: 300, settlementStatus: 'settled', settledAt: now, settledBy: 'Admin', comment: 'Achitat Revolut' },
      { id: 'p-a3', sortOrder: 3, firstName: 'Radu', lastName: 'Dumitrescu', phone: '0722555666', email: 'radu.d@example.com', emailNormalized: 'radu.d@example.com', level: 'intermediate1', currentGroupId: 'grp-elena', currentGroupName: 'Elena', isInstructor: false, deposit: 300, settlementStatus: 'unsettled', comment: '' },
      { id: 'p-a4', sortOrder: 4, firstName: 'Sofia', lastName: 'Marinescu', phone: '0722777888', email: 'sofia.m@example.com', emailNormalized: 'sofia.m@example.com', level: 'intermediate2', pricingCategoryOverride: 'C', currentGroupId: 'grp-elena', currentGroupName: 'Elena', isInstructor: false, deposit: 200, settlementStatus: 'unsettled', comment: 'Sub 12 ani — tarif Copil (C)' },
      { id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', phone: '0744100200', email: 'alex@pdf.example', isInstructor: true, linkedUserId: 'instr-alex', deposit: 0, settlementStatus: 'settled' },
      { id: 'instr-elena', sortOrder: 1002, firstName: 'Elena', lastName: 'Radu', phone: '0744300400', email: 'elena@pdf.example', isInstructor: true, linkedUserId: 'instr-elena', deposit: 0, settlementStatus: 'settled' },
    ],
    liftEvents: [
      { id: 'le-1', day: '2027-01-14', timestamp: '2027-01-14T09:30:00.000Z', personId: 'p-a1', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: 'gondola', locationName: POIANA_BRASOV_LOCATION_NAME, points: 6, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-2', day: '2027-01-14', timestamp: '2027-01-14T10:15:00.000Z', personId: 'p-a1', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'ruia-j', liftName: 'Ruia (J)', liftType: 'chairlift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 4, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-3', day: '2027-01-14', timestamp: '2027-01-14T10:16:30.000Z', personId: 'p-a1', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-elena', isGuestLift: true, pricingMode: 'points', liftId: 'ruia-j', liftName: 'Ruia (J)', liftType: 'chairlift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 4, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-2', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-4', day: '2027-01-15', timestamp: '2027-01-15T11:00:00.000Z', personId: 'p-a1', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'capra-neagra-a', liftName: 'Capra Neagră (A)', liftType: 'cable_car', locationName: POIANA_BRASOV_LOCATION_NAME, points: 60, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-5', day: '2027-01-16', timestamp: '2027-01-16T11:00:00.000Z', personId: 'p-a1', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: 'gondola', locationName: POIANA_BRASOV_LOCATION_NAME, points: 38, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-6', day: '2027-01-14', timestamp: '2027-01-14T09:30:00.000Z', personId: 'p-a2', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: 'gondola', locationName: POIANA_BRASOV_LOCATION_NAME, points: 48, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-7', day: '2027-01-15', timestamp: '2027-01-15T09:30:00.000Z', personId: 'p-a2', personIsInstructor: false, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'ruia-j', liftName: 'Ruia (J)', liftType: 'chairlift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 32, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-8', day: '2027-01-14', timestamp: '2027-01-14T10:00:00.000Z', personId: 'p-a3', personIsInstructor: false, personGroupIdAtTime: 'grp-elena', recordedByUid: 'instr-elena', isGuestLift: false, pricingMode: 'points', liftId: 'lupului-i', liftName: 'Lupului (I)', liftType: 'chairlift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 40, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-2', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-9', day: '2027-01-14', timestamp: '2027-01-14T10:00:00.000Z', personId: 'p-a4', personIsInstructor: false, personGroupIdAtTime: 'grp-elena', recordedByUid: 'instr-elena', isGuestLift: false, pricingMode: 'points', liftId: 'bradul-d', liftName: 'Bradul (D)', liftType: 'skilift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 30, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-c-1', cardType: 'C', source: 'pwa_instructor', createdAt: now },
      { id: 'le-10', day: '2027-01-14', timestamp: '2027-01-14T09:30:00.000Z', personId: 'instr-alex', personIsInstructor: true, personGroupIdAtTime: 'grp-alex', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: 'gondola', locationName: POIANA_BRASOV_LOCATION_NAME, points: 54, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
      { id: 'le-11', day: '2027-01-14', timestamp: '2027-01-14T10:00:00.000Z', personId: 'instr-elena', personIsInstructor: true, personGroupIdAtTime: 'grp-elena', recordedByUid: 'instr-elena', isGuestLift: false, pricingMode: 'points', liftId: 'lupului-i', liftName: 'Lupului (I)', liftType: 'chairlift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 42, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-a-2', cardType: 'A', source: 'pwa_instructor', createdAt: now },
    ],
    payments: [
      { id: 'pay-a2', participantId: 'p-a2', day: '2027-01-17', amountRon: 36, kind: 'checkout_settlement', method: 'revolut', createdByUid: 'admin', createdAt: now, note: 'Decont final Revolut' },
    ],
    cards: [
      { id: 'card-a-1', serialNumber: '1640-1', cardType: 'A', assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 40, pointsLoadedInCamp: 240, pointsAfterCampReal: 36, status: 'active' },
      { id: 'card-a-2', serialNumber: '1639-3', cardType: 'A', assignedInstructorUid: 'instr-elena', assignedInstructorName: 'Elena Radu', pointsBeforeCamp: 0, pointsLoadedInCamp: 240, pointsAfterCampReal: 152, status: 'active' },
      { id: 'card-c-1', serialNumber: '3377-2', cardType: 'C', assignedInstructorUid: 'instr-elena', assignedInstructorName: 'Elena Radu', pointsBeforeCamp: 60, pointsLoadedInCamp: 0, pointsAfterCampReal: 30, status: 'active' },
    ],
    cardTransactions: [
      { id: 'tx-1', kind: 'introduced', cardType: 'A', date: '2027-01-14', cardCount: 2, pointsPerCard: 240, totalPoints: 480, costRon: 0, comment: 'Din stoc sezon' },
    ],
    expenses: [
      { id: 'exp-1', kind: 'other', date: '2027-01-14', reason: 'Parcare Poiana Brașov (4 zile)', amountRon: 360 },
      { id: 'exp-2', kind: 'private_car', date: '2027-01-17', reason: 'Transport auto Alex', driverName: 'Alex Munteanu', km: 72, ratePerKm: 1.5, amountRon: 108 },
    ],
    alerts: [
      { id: 'al-1', type: 'meetup', createdByUid: 'instr-alex', createdByName: 'Alex Munteanu', message: 'Ne vedem la 13:00 la Cabana Postăvarul pentru prânz', status: 'open', createdAt: now },
    ],
    auditLogs: [
      { id: 'aud-1', actorUid: 'admin', actorName: 'Admin', actorRole: 'admin', action: 'CAMP_CREATED', entityType: 'camp', entityId: adultCampId, timestamp: now },
    ],
  };

  // 2. Tabără Copii — Poiana Brașov (cartele A pentru instructori + cartele C pentru copii)
  const kidsCampId = 'camp-copii-2027';
  const kidsDays = ['2027-01-04', '2027-01-05', '2027-01-06', '2027-01-07'];
  const kidsBundle: CampBundle = {
    camp: {
      id: kidsCampId,
      name: 'Copii 1 — Poiana Brașov',
      campCode: 'copii1-2027',
      joinCode: 'pdfcopii',
      campType: 'kids',
      pricingCategory: 'C',
      locationMode: 'poiana_brasov',
      skiDays: kidsDays,
      status: 'active',
      pricing: { ...DEFAULT_PRICING_2024 },
      lifts: [...POIANA_BRASOV_DEFAULT_LIFTS],
      cashier: { openingBalance: 0, realCashCounted: null },
      instructorIds: ['instr-elena'],
      createdAt: now,
      updatedAt: now,
    },
    groups: [
      { id: 'grp-kids-elena', name: 'Grupa Elena (Copii)', instructorUid: 'instr-elena', instructorName: 'Elena Radu', discipline: 'ski', colorHex: '#156e3e', createdAt: now },
    ],
    participants: [
      { id: 'p-c1', sortOrder: 1, firstName: 'Luca', lastName: 'Stan', phone: '0733111222', email: 'parinte.stan@example.com', emailNormalized: 'parinte.stan@example.com', level: 'beginner', currentGroupId: 'grp-kids-elena', currentGroupName: 'Elena', isInstructor: false, deposit: 150, settlementStatus: 'unsettled', comment: 'Frate cu Emma' },
      { id: 'p-c2', sortOrder: 2, firstName: 'Emma', lastName: 'Stan', phone: '0733111222', email: 'parinte.stan@example.com', emailNormalized: 'parinte.stan@example.com', level: 'intermediate1', currentGroupId: 'grp-kids-elena', currentGroupName: 'Elena', isInstructor: false, deposit: 200, settlementStatus: 'unsettled', comment: 'Frate cu Luca' },
      { id: 'instr-elena', sortOrder: 1001, firstName: 'Elena', lastName: 'Radu', phone: '0744300400', isInstructor: true, linkedUserId: 'instr-elena', deposit: 0, settlementStatus: 'settled' },
    ],
    liftEvents: [
      { id: 'lec-1', day: '2027-01-04', timestamp: '2027-01-04T10:00:00.000Z', personId: 'p-c1', personIsInstructor: false, personGroupIdAtTime: 'grp-kids-elena', recordedByUid: 'instr-elena', isGuestLift: false, pricingMode: 'points', liftId: 'bradul-d', liftName: 'Bradul (D)', liftType: 'skilift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 24, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-kc-1', cardType: 'C', source: 'pwa_instructor', createdAt: now },
      { id: 'lec-2', day: '2027-01-05', timestamp: '2027-01-05T10:00:00.000Z', personId: 'p-c2', personIsInstructor: false, personGroupIdAtTime: 'grp-kids-elena', recordedByUid: 'instr-elena', isGuestLift: false, pricingMode: 'points', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: 'gondola', locationName: POIANA_BRASOV_LOCATION_NAME, points: 42, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-kc-1', cardType: 'C', source: 'pwa_instructor', createdAt: now },
      { id: 'lec-3', day: '2027-01-04', timestamp: '2027-01-04T10:00:00.000Z', personId: 'instr-elena', personIsInstructor: true, personGroupIdAtTime: 'grp-kids-elena', recordedByUid: 'instr-elena', isGuestLift: false, pricingMode: 'points', liftId: 'bradul-d', liftName: 'Bradul (D)', liftType: 'skilift', locationName: POIANA_BRASOV_LOCATION_NAME, points: 36, directCostRon: 0, paidDirectlyByParticipant: false, cardId: 'card-ka-1', cardType: 'A', source: 'pwa_instructor', createdAt: now },
    ],
    payments: [],
    cards: [
      { id: 'card-ka-1', serialNumber: '0403-5', cardType: 'A', assignedInstructorUid: 'instr-elena', assignedInstructorName: 'Elena Radu', pointsBeforeCamp: 0, pointsLoadedInCamp: 240, pointsAfterCampReal: 204, status: 'active' },
      { id: 'card-kc-1', serialNumber: '6090-8', cardType: 'C', assignedInstructorUid: 'instr-elena', assignedInstructorName: 'Elena Radu', pointsBeforeCamp: 0, pointsLoadedInCamp: 80, pointsAfterCampReal: 14, status: 'active', notes: 'Sold scăzut — necesită reîncărcare!' },
    ],
    cardTransactions: [
      { id: 'txk-1', kind: 'introduced', cardType: 'A', date: '2027-01-04', cardCount: 1, pointsPerCard: 240, totalPoints: 240, costRon: 0 },
      { id: 'txk-2', kind: 'introduced', cardType: 'C', date: '2027-01-04', cardCount: 1, pointsPerCard: 80, totalPoints: 80, costRon: 0 },
    ],
    expenses: [
      { id: 'expk-1', kind: 'other', date: '2027-01-04', reason: 'Parcare', amountRon: 180 },
    ],
    alerts: [],
    auditLogs: [],
  };

  // 3. Tabără Ski de Tură — Multi-location (Poiana Brașov + Sinaia + Bâlea)
  const tourCampId = 'camp-skitura-2027';
  const tourDays = ['2027-02-20', '2027-02-21', '2027-02-22'];
  const tourBundle: CampBundle = {
    camp: {
      id: tourCampId,
      name: 'Ski de Tură — Postăvarul & Bucegi',
      campCode: 'skitura-2027',
      joinCode: 'pdftura',
      campType: 'ski_touring',
      pricingCategory: 'A',
      locationMode: 'multi_location',
      skiDays: tourDays,
      status: 'active',
      pricing: { ...DEFAULT_PRICING_2024 },
      lifts: [...POIANA_BRASOV_DEFAULT_LIFTS],
      cashier: { openingBalance: 0, realCashCounted: null },
      instructorIds: ['instr-alex'],
      createdAt: now,
      updatedAt: now,
    },
    groups: [
      { id: 'grp-tour', name: 'Echipa Tură (Alex)', instructorUid: 'instr-alex', instructorName: 'Alex Munteanu', discipline: 'ski', colorHex: '#a15407', createdAt: now },
    ],
    participants: [
      { id: 'p-t1', sortOrder: 1, firstName: 'Cristian', lastName: 'Vasile', phone: '0755123456', email: 'cristian.v@example.com', emailNormalized: 'cristian.v@example.com', level: 'advanced', currentGroupId: 'grp-tour', currentGroupName: 'Tură', isInstructor: false, deposit: 150, settlementStatus: 'unsettled', comment: '' },
      { id: 'p-t2', sortOrder: 2, firstName: 'Ioana', lastName: 'Neagu', phone: '0755654321', email: 'ioana.n@example.com', emailNormalized: 'ioana.n@example.com', level: 'advanced', currentGroupId: 'grp-tour', currentGroupName: 'Tură', isInstructor: false, deposit: 150, settlementStatus: 'unsettled', comment: '' },
      { id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', isInstructor: true, linkedUserId: 'instr-alex', deposit: 0, settlementStatus: 'settled' },
    ],
    liftEvents: [
      { id: 'let-1', day: '2027-02-20', timestamp: '2027-02-20T09:00:00.000Z', personId: 'p-t1', personIsInstructor: false, personGroupIdAtTime: 'grp-tour', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'points', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: 'gondola', locationName: POIANA_BRASOV_LOCATION_NAME, points: 6, directCostRon: 0, paidDirectlyByParticipant: false, source: 'pwa_instructor', createdAt: now },
      { id: 'let-2', day: '2027-02-21', timestamp: '2027-02-21T08:45:00.000Z', personId: 'p-t1', personIsInstructor: false, personGroupIdAtTime: 'grp-tour', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'direct_ron', liftId: 'sinaia-gondola', liftName: 'Telegondola Sinaia (Cota 2000)', liftType: 'gondola', locationName: 'Sinaia', points: 0, directCostRon: 85, paidDirectlyByParticipant: false, source: 'pwa_instructor', createdAt: now },
      { id: 'let-3', day: '2027-02-22', timestamp: '2027-02-22T09:15:00.000Z', personId: 'p-t1', personIsInstructor: false, personGroupIdAtTime: 'grp-tour', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'direct_ron', liftId: 'balea-telecabina', liftName: 'Telecabina Bâlea Lac', liftType: 'cable_car', locationName: 'Bâlea Lac', points: 0, directCostRon: 120, paidDirectlyByParticipant: true, source: 'pwa_instructor', createdAt: now },
      { id: 'let-4', day: '2027-02-21', timestamp: '2027-02-21T08:45:00.000Z', personId: 'p-t2', personIsInstructor: false, personGroupIdAtTime: 'grp-tour', recordedByUid: 'instr-alex', isGuestLift: false, pricingMode: 'direct_ron', liftId: 'sinaia-gondola', liftName: 'Telegondola Sinaia (Cota 2000)', liftType: 'gondola', locationName: 'Sinaia', points: 0, directCostRon: 85, paidDirectlyByParticipant: true, source: 'pwa_instructor', createdAt: now },
    ],
    payments: [],
    cards: [],
    cardTransactions: [],
    expenses: [],
    alerts: [],
    auditLogs: [],
  };

  return {
    seasons: [{ ...DEFAULT_SEASON_CATALOG }],
    camps: {
      [adultCampId]: adultBundle,
      [kidsCampId]: kidsBundle,
      [tourCampId]: tourBundle,
    },
  };
}
