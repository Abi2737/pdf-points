import { DUPLICATE_LIFT_WINDOW_MS } from './constants.js';
import {
  RON_DENOMINATIONS,
  type Camp,
  type CampExpense,
  type CampPricingConfig,
  type CardTransaction,
  type CashDenominations,
  type CashierState,
  type LiftEvent,
  type Participant,
  type Payment,
  type PricingCategory,
  type PricingTier,
  type SkiCard,
} from './types.js';

/**
 * Sums a RON banknote count map (e.g. { '500': 1, '200': 15 } -> 3500 RON).
 */
export function sumCashDenominations(denominations?: CashDenominations | null): number {
  if (!denominations) return 0;
  let total = 0;
  for (const denom of RON_DENOMINATIONS) {
    const count = denominations[`${denom}`] ?? 0;
    if (Number.isFinite(count) && count > 0) {
      total += denom * count;
    }
  }
  return total;
}

/**
 * Mirrors Excel's ROUNDUP(value, decimals) while guarding against binary floating-point
 * artifacts (e.g. 10 * 4.2 = 42.00000000000001 must stay 42, not round up to 43).
 */
export function excelRoundUp(value: number, decimals = 0): number {
  if (!Number.isFinite(value) || value === 0) return 0;
  const factor = Math.pow(10, decimals);
  const scaled = value * factor;
  const eps = 1e-9;
  const rounded =
    scaled > 0
      ? Math.ceil(scaled - eps)
      : Math.floor(scaled + eps);
  return rounded / factor;
}

export interface ResolvedPricing {
  discountedCardPriceAdult: number;
  discountedCardPriceChild: number;
  realPointPriceAdult: number;
  realPointPriceChild: number;
  realPointPriceAdultRounded: number;
  realPointPriceChildRounded: number;
  fixedPointPriceAdultRounded: number;
  fixedPointPriceChildRounded: number;
}

export function resolvePricing(pricing: CampPricingConfig): ResolvedPricing {
  const discountMultiplier = 1 - pricing.discountPercent / 100;
  const discountedCardPriceAdult = pricing.officialCardPriceAdult * discountMultiplier;
  const discountedCardPriceChild = pricing.officialCardPriceChild * discountMultiplier;

  const realPointPriceAdult =
    pricing.realPointPriceAdultOverride != null
      ? pricing.realPointPriceAdultOverride
      : pricing.officialCardPointsAdult > 0
        ? discountedCardPriceAdult / pricing.officialCardPointsAdult
        : 0;

  const realPointPriceChild =
    pricing.realPointPriceChildOverride != null
      ? pricing.realPointPriceChildOverride
      : pricing.officialCardPointsChild > 0
        ? discountedCardPriceChild / pricing.officialCardPointsChild
        : 0;

  return {
    discountedCardPriceAdult,
    discountedCardPriceChild,
    realPointPriceAdult,
    realPointPriceChild,
    realPointPriceAdultRounded: excelRoundUp(realPointPriceAdult, 1),
    realPointPriceChildRounded: excelRoundUp(realPointPriceChild, 1),
    fixedPointPriceAdultRounded: excelRoundUp(pricing.fixedPointPriceAdult, 1),
    fixedPointPriceChildRounded: excelRoundUp(pricing.fixedPointPriceChild, 1),
  };
}

export function resolvePersonPricingTier(
  person: Participant,
  campCategory: PricingCategory,
): PricingTier {
  if (person.isInstructor) return 'real_adult';
  if (person.pricingTierOverride) return person.pricingTierOverride;
  const cat = person.pricingCategoryOverride ?? campCategory;
  return cat === 'C' ? 'fixed_child' : 'fixed_adult';
}

export interface PersonFinancialSummary {
  participant: Participant;
  effectiveCategory: PricingCategory;
  effectiveTier: PricingTier;
  unitPointRateRon: number;
  pointsByDay: Record<string, number>;
  totalPoints: number;
  pointsCostRon: number;
  /** Ski touring / custom RON lifts billed through camp. */
  directCostRon: number;
  /** Ski touring lifts paid directly by participant (excluded from settlement). */
  paidDirectlyRon: number;
  /** Manual +/- RON adjustments (e.g. -25 RON helmet credit, +100 RON rental). */
  adjustmentsRon: number;
  /** Total amount owed by participant to camp (RON). 0 for instructors. */
  totalRon: number;
  depositRon: number;
  paymentsByDay: Record<string, number>;
  additionalPaymentsRon: number;
  totalPaidRon: number;
  /** Surplus intentionally left by participant as a donation at check-out (RON). */
  donationRon: number;
  /** (deposit + additionalPayments) - totalRon - donationRon. >0 = refund due, <0 = owes camp, 0 = settled. */
  balanceRon: number;
}

export interface CategoryPointsControl {
  pointsBeforeCamp: number;
  pointsBought: number;
  pointsIntroduced: number;
  pointsAddedTotal: number;
  pointsUsed: number;
  calculatedRestPoints: number;
  realPointsOnCards: number;
  excessOrMissingPoints: number;
}

export interface CardReconciliation {
  card: SkiCard;
  pointsUsedTracked: number;
  estimatedRemaining: number;
  differenceVsReal: number | null;
}

export interface CashierSummary {
  openingBalance: number;
  collectedTotalRon: number;
  collectedCashRon: number;
  collectedNonCashRon: number;
  skiPassPaymentRon: number;
  otherExpensesPaymentRon: number;
  cashClosingBalance: number;
  realCashCounted: number | null;
  cashDifference: number | null;
}

export interface MoneyBalanceSummary {
  amountCollectedRon: number;
  amountSpentParticipantsRealRon: number;
  amountSpentInstructorsRealRon: number;
  valueExcessOrMissingPointsRon: number;
  otherExpensesRon: number;
  privateCarsExpensesRon: number;
  totalExpensesRon: number;
  totalDonationsRon: number;
  amountRemainingRon: number;
}

export interface CampFinancialReport {
  pricing: ResolvedPricing;
  participants: PersonFinancialSummary[];
  instructors: PersonFinancialSummary[];
  totals: {
    participantPointsAdult: number;
    participantPointsChild: number;
    instructorPoints: number;
    totalBilledRon: number;
    totalDepositsRon: number;
    totalAdditionalPaymentsRon: number;
    totalCollectedRon: number;
    totalDonationsRon: number;
    totalBalanceRon: number;
    settledCount: number;
    unsettledCount: number;
  };
  pointsControl: {
    adult: CategoryPointsControl;
    child: CategoryPointsControl;
  };
  cardReconciliations: CardReconciliation[];
  cashier: CashierSummary;
  moneyBalance: MoneyBalanceSummary;
}

export interface CampCalculationInput {
  camp: Pick<Camp, 'pricingCategory' | 'pricing' | 'skiDays' | 'cashier'>;
  participants: Participant[];
  liftEvents: LiftEvent[];
  payments: Payment[];
  cards: SkiCard[];
  cardTransactions: CardTransaction[];
  expenses: CampExpense[];
}

export function calculateCampFinancialReport(
  input: CampCalculationInput,
): CampFinancialReport {
  const { camp, participants, liftEvents, payments, cards, cardTransactions, expenses } = input;
  const resolved = resolvePricing(camp.pricing);

  const activeLifts = liftEvents.filter((e) => !e.deleted);

  const liftsByPerson = new Map<string, LiftEvent[]>();
  const pointsByCard = new Map<string, number>();

  for (const ev of activeLifts) {
    const list = liftsByPerson.get(ev.personId);
    if (list) {
      list.push(ev);
    } else {
      liftsByPerson.set(ev.personId, [ev]);
    }
    if (ev.cardId && ev.pricingMode === 'points') {
      pointsByCard.set(ev.cardId, (pointsByCard.get(ev.cardId) ?? 0) + ev.points);
    }
  }

  const paymentsByPerson = new Map<string, Payment[]>();
  for (const p of payments) {
    const list = paymentsByPerson.get(p.participantId);
    if (list) {
      list.push(p);
    } else {
      paymentsByPerson.set(p.participantId, [p]);
    }
  }

  const participantSummaries: PersonFinancialSummary[] = [];
  const instructorSummaries: PersonFinancialSummary[] = [];

  let participantPointsAdult = 0;
  let participantPointsChild = 0;
  let instructorPoints = 0;
  let totalDirectCostParticipants = 0;
  let totalDirectCostInstructors = 0;
  let totalBilledRon = 0;
  let totalDepositsRon = 0;
  let totalAdditionalPaymentsRon = 0;
  let totalCollectedRon = 0;
  let totalDonationsRon = 0;
  let totalCollectedCashRon = 0;
  let totalCollectedNonCashRon = 0;
  let totalBalanceRon = 0;
  let settledCount = 0;
  let unsettledCount = 0;

  const sortedPeople = [...participants].sort((a, b) => a.sortOrder - b.sortOrder);

  for (const person of sortedPeople) {
    const effectiveTier = resolvePersonPricingTier(person, camp.pricingCategory);
    const effectiveCategory: PricingCategory =
      effectiveTier === 'fixed_child' || effectiveTier === 'real_child' ? 'C' : 'A';

    const personLifts = liftsByPerson.get(person.id) ?? [];
    const pointsByDay: Record<string, number> = {};
    for (const day of camp.skiDays) {
      pointsByDay[day] = 0;
    }

    let totalPoints = 0;
    let directCostRon = 0;
    let paidDirectlyRon = 0;

    for (const ev of personLifts) {
      if (ev.pricingMode === 'points') {
        pointsByDay[ev.day] = (pointsByDay[ev.day] ?? 0) + ev.points;
        totalPoints += ev.points;
      } else if (ev.pricingMode === 'direct_ron') {
        if (ev.paidDirectlyByParticipant) {
          paidDirectlyRon += ev.directCostRon;
        } else {
          directCostRon += ev.directCostRon;
        }
      }
    }

    const unitPointRateRon =
      effectiveTier === 'fixed_adult'
        ? resolved.fixedPointPriceAdultRounded
        : effectiveTier === 'fixed_child'
          ? resolved.fixedPointPriceChildRounded
          : effectiveTier === 'real_adult'
            ? resolved.realPointPriceAdultRounded
            : resolved.realPointPriceChildRounded;

    const pointsCostRon = person.isInstructor
      ? 0
      : totalPoints > 0
        ? excelRoundUp(totalPoints * unitPointRateRon, 0)
        : 0;

    const adjustmentsRon = person.isInstructor
      ? 0
      : (person.adjustments ?? []).reduce((sum, adj) => sum + adj.amountRon, 0);

    const totalRon = person.isInstructor ? 0 : pointsCostRon + directCostRon + adjustmentsRon;

    const personPayments = paymentsByPerson.get(person.id) ?? [];
    const paymentsByDay: Record<string, number> = {};
    for (const day of camp.skiDays) {
      paymentsByDay[day] = 0;
    }

    let additionalPaymentsRon = 0;
    let nonCashForPerson = 0;

    for (const pay of personPayments) {
      if (pay.kind === 'deposit') {
        // Initial deposit is stored on participant.deposit; skip duplicate deposit entries if any
        continue;
      }
      paymentsByDay[pay.day] = (paymentsByDay[pay.day] ?? 0) + pay.amountRon;
      additionalPaymentsRon += pay.amountRon;
      if (pay.method !== 'cash') {
        nonCashForPerson += pay.amountRon;
      }
    }

    const depositRon = person.isInstructor ? 0 : person.deposit;
    const donationRon = person.isInstructor ? 0 : (person.donationRon ?? 0);
    const totalPaidRon = depositRon + additionalPaymentsRon;
    const balanceRon = totalPaidRon - totalRon - donationRon;

    const summary: PersonFinancialSummary = {
      participant: person,
      effectiveCategory,
      effectiveTier,
      unitPointRateRon,
      pointsByDay,
      totalPoints,
      pointsCostRon,
      directCostRon,
      paidDirectlyRon,
      adjustmentsRon,
      totalRon,
      depositRon,
      paymentsByDay,
      additionalPaymentsRon,
      totalPaidRon,
      donationRon,
      balanceRon,
    };

    if (person.isInstructor) {
      instructorSummaries.push(summary);
      instructorPoints += totalPoints;
      totalDirectCostInstructors += directCostRon;
    } else {
      participantSummaries.push(summary);
      if (effectiveCategory === 'A') {
        participantPointsAdult += totalPoints;
      } else {
        participantPointsChild += totalPoints;
      }
      totalDirectCostParticipants += directCostRon;
      totalBilledRon += totalRon;
      totalDepositsRon += depositRon;
      totalAdditionalPaymentsRon += additionalPaymentsRon;
      totalCollectedRon += totalPaidRon;
      totalDonationsRon += donationRon;
      totalCollectedNonCashRon += nonCashForPerson;
      totalCollectedCashRon += totalPaidRon - nonCashForPerson;
      totalBalanceRon += balanceRon;
      if (person.settlementStatus === 'settled') {
        settledCount += 1;
      } else {
        unsettledCount += 1;
      }
    }
  }

  // Points Control per category (Adult includes instructor points, matching Excel U79 = J82 + J80)
  const buildPointsControl = (category: PricingCategory): CategoryPointsControl => {
    const catCards = cards.filter((c) => c.cardType === category);
    const pointsBeforeCamp = catCards.reduce((sum, c) => sum + c.pointsBeforeCamp, 0);
    const realPointsOnCards = catCards.reduce((sum, c) => sum + (c.pointsAfterCampReal ?? 0), 0);

    const catTx = cardTransactions.filter((t) => t.cardType === category);
    const pointsBought = catTx
      .filter((t) => t.kind === 'bought')
      .reduce((sum, t) => sum + t.totalPoints, 0);
    const pointsIntroduced = catTx
      .filter((t) => t.kind === 'introduced')
      .reduce((sum, t) => sum + t.totalPoints, 0);

    const pointsAddedTotal = pointsBought + pointsIntroduced;
    const pointsUsed =
      category === 'A' ? participantPointsAdult + instructorPoints : participantPointsChild;
    const calculatedRestPoints = pointsBeforeCamp + pointsAddedTotal - pointsUsed;
    const excessOrMissingPoints = realPointsOnCards - calculatedRestPoints;

    return {
      pointsBeforeCamp,
      pointsBought,
      pointsIntroduced,
      pointsAddedTotal,
      pointsUsed,
      calculatedRestPoints,
      realPointsOnCards,
      excessOrMissingPoints,
    };
  };

  const pointsControlAdult = buildPointsControl('A');
  const pointsControlChild = buildPointsControl('C');

  const cardReconciliations: CardReconciliation[] = cards.map((card) => {
    const pointsUsedTracked = pointsByCard.get(card.id) ?? 0;
    const estimatedRemaining = card.pointsBeforeCamp + card.pointsLoadedInCamp - pointsUsedTracked;
    const differenceVsReal =
      card.pointsAfterCampReal !== null ? card.pointsAfterCampReal - estimatedRemaining : null;
    return {
      card,
      pointsUsedTracked,
      estimatedRemaining,
      differenceVsReal,
    };
  });

  // Expenses
  let otherExpensesRon = 0;
  let privateCarsExpensesRon = 0;
  for (const exp of expenses) {
    if (exp.kind === 'private_car') {
      const amount =
        exp.amountRon || (exp.km && exp.ratePerKm ? exp.km * exp.ratePerKm : 0);
      privateCarsExpensesRon += amount;
    } else {
      otherExpensesRon += exp.amountRon;
    }
  }
  const totalExpensesRon = otherExpensesRon + privateCarsExpensesRon;

  // Ski pass cash payments (bought cards)
  const skiPassPaymentRon = cardTransactions
    .filter((t) => t.kind === 'bought')
    .reduce((sum, t) => sum + t.costRon, 0);

  // Cashier (matches Excel M68..O73)
  const cashierState: CashierState = camp.cashier ?? {
    openingBalance: 0,
    realCashCounted: null,
  };
  const cashClosingBalance =
    cashierState.openingBalance + totalCollectedCashRon - skiPassPaymentRon - totalExpensesRon;
  const cashDifference =
    cashierState.realCashCounted !== null
      ? cashierState.realCashCounted - cashClosingBalance
      : null;

  // Money Balance (matches Excel N78..N83)
  const amountSpentParticipantsRealRon =
    participantPointsAdult * resolved.realPointPriceAdult +
    participantPointsChild * resolved.realPointPriceChild +
    totalDirectCostParticipants;

  const amountSpentInstructorsRealRon =
    instructorPoints * resolved.realPointPriceAdult + totalDirectCostInstructors;

  const valueExcessOrMissingPointsRon =
    pointsControlAdult.excessOrMissingPoints * resolved.realPointPriceAdult +
    pointsControlChild.excessOrMissingPoints * resolved.realPointPriceChild;

  const amountRemainingRon =
    totalCollectedRon -
    amountSpentParticipantsRealRon -
    amountSpentInstructorsRealRon -
    totalExpensesRon +
    valueExcessOrMissingPointsRon;

  return {
    pricing: resolved,
    participants: participantSummaries,
    instructors: instructorSummaries,
    totals: {
      participantPointsAdult,
      participantPointsChild,
      instructorPoints,
      totalBilledRon,
      totalDepositsRon,
      totalAdditionalPaymentsRon,
      totalCollectedRon,
      totalDonationsRon,
      totalBalanceRon,
      settledCount,
      unsettledCount,
    },
    pointsControl: {
      adult: pointsControlAdult,
      child: pointsControlChild,
    },
    cardReconciliations,
    cashier: {
      openingBalance: cashierState.openingBalance,
      collectedTotalRon: totalCollectedRon,
      collectedCashRon: totalCollectedCashRon,
      collectedNonCashRon: totalCollectedNonCashRon,
      skiPassPaymentRon,
      otherExpensesPaymentRon: totalExpensesRon,
      cashClosingBalance,
      realCashCounted: cashierState.realCashCounted,
      cashDifference,
    },
    moneyBalance: {
      amountCollectedRon: totalCollectedRon,
      amountSpentParticipantsRealRon,
      amountSpentInstructorsRealRon,
      valueExcessOrMissingPointsRon,
      otherExpensesRon,
      privateCarsExpensesRon,
      totalExpensesRon,
      totalDonationsRon,
      amountRemainingRon,
    },
  };
}

export interface DuplicateLiftPair {
  originalEventId: string;
  duplicateEventId: string;
  personId: string;
  liftName: string;
  diffMs: number;
}

/**
 * Detects potential accidental duplicate lift recordings for the same person and lift
 * within the configured window (default: 3 minutes).
 */
export function findDuplicateLiftEvents(
  events: LiftEvent[],
  windowMs = DUPLICATE_LIFT_WINDOW_MS,
): DuplicateLiftPair[] {
  const active = events
    .filter((e) => !e.deleted)
    .sort((a, b) => Date.parse(a.timestamp) - Date.parse(b.timestamp));

  const lastByKey = new Map<string, LiftEvent>();
  const duplicates: DuplicateLiftPair[] = [];

  for (const ev of active) {
    const key = `${ev.personId}::${ev.liftName.trim().toLowerCase()}`;
    const prev = lastByKey.get(key);
    if (prev) {
      const diffMs = Math.abs(Date.parse(ev.timestamp) - Date.parse(prev.timestamp));
      if (diffMs <= windowMs) {
        duplicates.push({
          originalEventId: prev.id,
          duplicateEventId: ev.id,
          personId: ev.personId,
          liftName: ev.liftName,
          diffMs,
        });
      }
    }
    lastByKey.set(key, ev);
  }

  return duplicates;
}
