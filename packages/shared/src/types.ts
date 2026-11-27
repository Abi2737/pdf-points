export type UserRole = 'admin' | 'instructor';
export type Discipline = 'ski' | 'snowboard' | 'both';
export type AppLanguage = 'ro' | 'en';

export type CampType =
  | 'adult_ski'
  | 'adult_snowboard'
  | 'adult_mixed'
  | 'adolescents'
  | 'kids'
  | 'ski_touring';

/** 'A' = Adult pricing/card, 'C' = Child pricing/card (matches Excel cell J79 & card tables). */
export type PricingCategory = 'A' | 'C';

/**
 * Per-participant pricing tier:
 * - fixed_adult / fixed_child: standard camp rate (e.g. 4.2 / 2.6 RON/pt)
 * - real_adult / real_child: 20% discounted real card rate for staff/special cases (e.g. Adulti 4 row 4, Adolescenti row 49)
 */
export type PricingTier = 'fixed_adult' | 'fixed_child' | 'real_adult' | 'real_child';

export type LocationMode = 'poiana_brasov' | 'multi_location';
export type CampStatus = 'draft' | 'active' | 'locked' | 'archived';

export type SkillLevel =
  | 'beginner'
  | 'intermediate1'
  | 'intermediate2'
  | 'advanced';

export type LiftType = 'cable_car' | 'gondola' | 'chairlift' | 'skilift' | 'other';
export type LiftPricingMode = 'points' | 'direct_ron';
export type LiftEventSource =
  | 'mobile_instructor'
  | 'pwa_instructor'
  | 'web_admin_manual'
  | 'excel_import';

export type PaymentKind = 'deposit' | 'daily_payment' | 'refund' | 'checkout_settlement';
export type PaymentMethod = 'cash' | 'card' | 'revolut' | 'transfer';

export type CardStatus = 'active' | 'depleted' | 'returned';
export type CardTransactionKind = 'bought' | 'introduced';
export type ExpenseKind = 'other' | 'private_car';

export type TrackingMode = 'idle' | 'hybrid' | 'high_accuracy_gpx' | 'search_boost';
export type AlertType = 'lost_participant' | 'low_points' | 'meetup' | 'emergency';

export const RON_DENOMINATIONS = [500, 200, 100, 50, 20, 10, 5, 1] as const;
export type RonDenomination = (typeof RON_DENOMINATIONS)[number];
export type CashDenominations = Partial<Record<`${RonDenomination}`, number>>;

export interface ParticipantAdjustment {
  id: string;
  /** Positive = extra charge (e.g. +100 RON ski rental), negative = credit/offset (e.g. -25 RON helmet not taken). */
  amountRon: number;
  reason: string;
  createdAt: string;
}

export interface GeoPoint {
  lat: number;
  lng: number;
}

export interface UserProfile {
  uid: string;
  role: UserRole;
  firstName: string;
  lastName: string;
  email: string;
  phone?: string | null;
  discipline?: Discipline | null;
  preferredLanguage: AppLanguage;
  fcmTokens?: string[];
  stravaConnected?: boolean;
  active: boolean;
}

export interface LiftDefinition {
  id: string;
  name: string;
  code?: string;
  type: LiftType;
  defaultPoints: number;
  locationName: string;
  verticalMeters?: number;
  bottomCoords?: GeoPoint;
  topCoords?: GeoPoint;
  active: boolean;
}

export interface CampPricingConfig {
  officialCardPointsAdult: number;
  officialCardPriceAdult: number;
  officialCardPointsChild: number;
  officialCardPriceChild: number;
  /** Percentage discount on official card prices (e.g. 20 for 20% off). */
  discountPercent: number;
  /** Fixed price per point charged to adult participants (e.g. 4.2 RON). */
  fixedPointPriceAdult: number;
  /** Fixed price per point charged to child participants (e.g. 2.6 RON). */
  fixedPointPriceChild: number;
  /** Optional explicit override for real price/point; otherwise computed from discounted card price / points. */
  realPointPriceAdultOverride?: number | null;
  realPointPriceChildOverride?: number | null;
}

export interface SeasonCatalog {
  id: string;
  name: string;
  pricing: CampPricingConfig;
  suggestedDeposits: Record<SkillLevel, number>;
  defaultCarRatePerKm: number;
  defaultKmPerTrip: number;
  defaultLifts: LiftDefinition[];
}

export interface CashierState {
  openingBalance: number;
  realCashCounted: number | null;
  denominations?: CashDenominations;
  notes?: string;
}

export interface Camp {
  id: string;
  name: string;
  campCode: string;
  joinCode: string;
  campType: CampType;
  pricingCategory: PricingCategory;
  locationMode: LocationMode;
  /** ISO date strings YYYY-MM-DD in chronological order. */
  skiDays: string[];
  status: CampStatus;
  pricing: CampPricingConfig;
  lifts: LiftDefinition[];
  cashier: CashierState;
  instructorIds: string[];
  createdAt: string;
  updatedAt: string;
}

export interface Participant {
  id: string;
  sortOrder: number;
  firstName: string;
  lastName: string;
  phone?: string | null;
  email?: string | null;
  emailNormalized?: string | null;
  /** Reserved for future integration with the camp registration platform. */
  externalUserId?: string | null;
  level?: SkillLevel | null;
  /** Overrides camp-level pricingCategory when e.g. a child attends an adolescents/adult camp. */
  pricingCategoryOverride?: PricingCategory | null;
  /** Full 4-tier override supporting real discounted rate for staff/special cases. */
  pricingTierOverride?: PricingTier | null;
  currentGroupId?: string | null;
  currentGroupName?: string | null;
  isInstructor: boolean;
  linkedUserId?: string | null;
  /** Initial deposit paid at camp check-in (RON). */
  deposit: number;
  /** Optional surplus left by participant as a donation at check-out (RON). Keeps cash in Cashier while settling Balance to 0. */
  donationRon?: number;
  /** Optional manual +/- RON adjustments (e.g. -25 RON helmet credit, +100 RON rental). */
  adjustments?: ParticipantAdjustment[];
  settlementStatus: 'unsettled' | 'settled';
  settledAt?: string | null;
  settledBy?: string | null;
  comment?: string | null;
}

export interface SkiGroup {
  id: string;
  name: string;
  instructorUid: string;
  instructorName: string;
  discipline?: Discipline;
  colorHex?: string;
  createdAt: string;
}

export interface LiftEvent {
  id: string;
  /** ISO date YYYY-MM-DD. */
  day: string;
  /** ISO timestamp when the lift occurred. */
  timestamp: string;
  personId: string;
  personIsInstructor: boolean;
  personGroupIdAtTime?: string | null;
  recordedByUid: string;
  isGuestLift: boolean;
  pricingMode: LiftPricingMode;
  liftId: string;
  liftName: string;
  liftType: LiftType;
  locationName: string;
  /** Points deducted (0 when pricingMode === 'direct_ron'). */
  points: number;
  /** Direct monetary cost in RON for ski touring lifts (0 when pricingMode === 'points'). */
  directCostRon: number;
  /** If true, participant paid directly on site -> excluded from camp settlement total. */
  paidDirectlyByParticipant: boolean;
  cardId?: string | null;
  cardType?: PricingCategory | null;
  source: LiftEventSource;
  deleted?: boolean;
  duplicateWarningId?: string | null;
  coords?: GeoPoint | null;
  createdAt: string;
  updatedAt?: string;
  updatedByUid?: string;
}

export interface Payment {
  id: string;
  participantId: string;
  /** ISO date YYYY-MM-DD. */
  day: string;
  /** Positive = paid by participant; negative = refunded to participant. */
  amountRon: number;
  kind: PaymentKind;
  method: PaymentMethod;
  createdByUid: string;
  createdAt: string;
  note?: string | null;
}

export interface SkiCard {
  id: string;
  serialNumber: string;
  cardType: PricingCategory;
  assignedInstructorUid?: string | null;
  assignedInstructorName?: string | null;
  pointsBeforeCamp: number;
  pointsLoadedInCamp: number;
  pointsAfterCampReal: number | null;
  status: CardStatus;
  notes?: string | null;
}

export interface CardTransaction {
  id: string;
  kind: CardTransactionKind;
  cardType: PricingCategory;
  date: string;
  cardCount: number;
  pointsPerCard: number;
  totalPoints: number;
  /** Relevant for 'bought' transactions; 0 for 'introduced' from stock. */
  costRon: number;
  comment?: string | null;
}

export interface CampExpense {
  id: string;
  kind: ExpenseKind;
  date: string;
  reason: string;
  amountRon: number;
  driverName?: string | null;
  km?: number | null;
  ratePerKm?: number | null;
  trips?: number | null;
}

export interface LiveLocation {
  instructorUid: string;
  instructorName: string;
  groupName?: string | null;
  lat: number;
  lng: number;
  accuracyMeters: number;
  altitudeMeters?: number | null;
  batteryPercent?: number | null;
  mode: TrackingMode;
  lastLiftName?: string | null;
  updatedAt: string;
  activeLocationRequest?: {
    requestedByUid: string;
    requestedByName: string;
    expiresAt: string;
  } | null;
}

export interface CampAlert {
  id: string;
  type: AlertType;
  createdByUid: string;
  createdByName: string;
  participantId?: string | null;
  participantName?: string | null;
  message: string;
  lat?: number | null;
  lng?: number | null;
  status: 'open' | 'resolved';
  createdAt: string;
  resolvedAt?: string | null;
}

export interface GpxTrackStats {
  distanceKm: number;
  verticalDropM: number;
  verticalAscentM: number;
  maxSpeedKmh: number;
  durationMinutes: number;
  liftCount: number;
}

export interface DetectedGpxLift {
  id: string;
  matchedLiftId: string | null;
  matchedLiftName: string;
  startedAt: string;
  endedAt: string;
  ascentMeters: number;
  confidence: number;
  /** Cross-validation against instructor's manually recorded liftEvents (+/-5 min). */
  validationStatus: 'matched' | 'missing_manual_entry' | 'unmatched_lift';
  matchedLiftEventIds?: string[];
}

export interface DetectedGpxRun {
  id: string;
  pisteName: string;
  difficulty?: 'blue' | 'red' | 'black' | 'off_piste' | 'unknown';
  startedAt: string;
  endedAt: string;
  distanceKm: number;
  verticalDropM: number;
  maxSpeedKmh: number;
}

export interface GpxTrack {
  id: string;
  instructorUid: string;
  instructorName: string;
  groupId?: string | null;
  groupName?: string | null;
  day: string;
  storagePath: string;
  simplifiedPolyline: string;
  stats: GpxTrackStats;
  detectedLifts?: DetectedGpxLift[];
  detectedRuns?: DetectedGpxRun[];
  associatedParticipantIds: string[];
  startedAt: string;
  endedAt: string;
  uploadedAt: string;
}

export interface AuditLogEntry {
  id: string;
  actorUid: string;
  actorName: string;
  actorRole: UserRole;
  action: string;
  entityType: string;
  entityId: string;
  before?: unknown;
  after?: unknown;
  timestamp: string;
}
