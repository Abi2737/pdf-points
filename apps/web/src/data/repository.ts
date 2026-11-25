import type {
  AuditLogEntry,
  Camp,
  CampAlert,
  CampExpense,
  CardTransaction,
  ImportedCampData,
  LiftEvent,
  Participant,
  Payment,
  SeasonCatalog,
  SkiCard,
  SkiGroup,
} from '@pdf-points/shared';

export interface CampBundle {
  camp: Camp;
  participants: Participant[];
  groups: SkiGroup[];
  liftEvents: LiftEvent[];
  payments: Payment[];
  cards: SkiCard[];
  cardTransactions: CardTransaction[];
  expenses: CampExpense[];
  alerts: CampAlert[];
  auditLogs: AuditLogEntry[];
}

/**
 * Backend-agnostic Data Repository contract (NAS / Docker portable).
 * UI components NEVER import Firestore or Firebase Auth directly — only this interface.
 */
export interface CampDataRepository {
  readonly backendName: 'local' | 'firebase';

  // Global catalogs
  listSeasons(): Promise<SeasonCatalog[]>;
  saveSeason(season: SeasonCatalog): Promise<void>;

  // Camps
  listCamps(): Promise<Camp[]>;
  getCampBundle(campId: string): Promise<CampBundle | null>;
  createCamp(camp: Camp): Promise<Camp>;
  createCampFromExcel(imported: ImportedCampData): Promise<Camp>;
  updateCamp(campId: string, patch: Partial<Camp>, actorName: string): Promise<void>;
  deleteCamp(campId: string): Promise<void>;

  // Participants & Groups
  upsertParticipant(campId: string, participant: Participant, actorName: string): Promise<void>;
  deleteParticipant(campId: string, participantId: string, actorName: string): Promise<void>;
  upsertGroup(campId: string, group: SkiGroup): Promise<void>;

  // Lift events (append-only + soft delete)
  addLiftEvents(campId: string, events: LiftEvent[], actorName: string): Promise<void>;
  updateLiftEvent(campId: string, eventId: string, patch: Partial<LiftEvent>, actorName: string): Promise<void>;

  // Payments
  addPayment(campId: string, payment: Payment, actorName: string): Promise<void>;
  deletePayment(campId: string, paymentId: string, actorName: string): Promise<void>;

  // Physical Cards & Transactions
  upsertCard(campId: string, card: SkiCard, actorName: string): Promise<void>;
  deleteCard(campId: string, cardId: string): Promise<void>;
  addCardTransaction(campId: string, tx: CardTransaction): Promise<void>;
  deleteCardTransaction(campId: string, txId: string): Promise<void>;

  // Expenses
  addExpense(campId: string, expense: CampExpense): Promise<void>;
  deleteExpense(campId: string, expenseId: string): Promise<void>;

  // 1-tap Alerts
  addAlert(campId: string, alert: CampAlert): Promise<void>;
  resolveAlert(campId: string, alertId: string): Promise<void>;

  // Reactive subscription for live updates
  subscribe(listener: () => void): () => void;
}
