import { POIANA_BRASOV_DEFAULT_LIFTS } from '@pdf-points/shared';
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
import type { CampBundle, CampDataRepository } from './repository';
import { createInitialSeedData } from './seedData';

const STORAGE_KEY = 'pdf_points_v2_store';

interface LocalStore {
  seasons: SeasonCatalog[];
  camps: Record<string, CampBundle>;
}

function makeId(prefix: string): string {
  if (typeof crypto !== 'undefined' && 'randomUUID' in crypto) {
    return `${prefix}-${crypto.randomUUID().slice(0, 8)}`;
  }
  return `${prefix}-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
}

function slugify(value: string): string {
  return value
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 32);
}

export class LocalCampRepository implements CampDataRepository {
  readonly backendName = 'local' as const;
  private store: LocalStore;
  private listeners = new Set<() => void>();

  constructor() {
    this.store = this.load();
  }

  private load(): LocalStore {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw) as LocalStore;
        if (parsed && parsed.camps && Array.isArray(parsed.seasons)) {
          return parsed;
        }
      }
    } catch {
      // ignore corrupted local storage and re-seed
    }
    const seed = createInitialSeedData();
    this.persist(seed);
    return seed;
  }

  private persist(next: LocalStore): void {
    this.store = next;
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
    } catch {
      // ignore quota errors
    }
    for (const listener of this.listeners) {
      listener();
    }
  }

  private appendAudit(
    bundle: CampBundle,
    action: string,
    entityType: string,
    entityId: string,
    actorName: string,
    before?: unknown,
    after?: unknown,
  ): void {
    const entry: AuditLogEntry = {
      id: makeId('aud'),
      actorUid: actorName.toLowerCase().replace(/\s+/g, '-'),
      actorName,
      actorRole: actorName === 'Admin' ? 'admin' : 'instructor',
      action,
      entityType,
      entityId,
      before,
      after,
      timestamp: new Date().toISOString(),
    };
    bundle.auditLogs = [entry, ...bundle.auditLogs].slice(0, 250);
  }

  subscribe(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => {
      this.listeners.delete(listener);
    };
  }

  async listSeasons(): Promise<SeasonCatalog[]> {
    return [...this.store.seasons];
  }

  async saveSeason(season: SeasonCatalog): Promise<void> {
    const idx = this.store.seasons.findIndex((s) => s.id === season.id);
    const seasons = [...this.store.seasons];
    if (idx >= 0) {
      seasons[idx] = season;
    } else {
      seasons.push(season);
    }
    this.persist({ ...this.store, seasons });
  }

  async listCamps(): Promise<Camp[]> {
    return Object.values(this.store.camps)
      .map((b) => b.camp)
      .sort((a, b) => (b.skiDays[0] ?? '').localeCompare(a.skiDays[0] ?? ''));
  }

  async getCampBundle(campId: string): Promise<CampBundle | null> {
    const found = this.store.camps[campId];
    return found ? structuredClone(found) : null;
  }

  async createCamp(camp: Camp): Promise<Camp> {
    const bundle: CampBundle = {
      camp,
      participants: [],
      groups: [],
      liftEvents: [],
      payments: [],
      cards: [],
      cardTransactions: [],
      expenses: [],
      alerts: [],
      auditLogs: [
        {
          id: makeId('aud'),
          actorUid: 'admin',
          actorName: 'Admin',
          actorRole: 'admin',
          action: 'CAMP_CREATED',
          entityType: 'camp',
          entityId: camp.id,
          timestamp: new Date().toISOString(),
        },
      ],
    };
    this.persist({
      ...this.store,
      camps: { ...this.store.camps, [camp.id]: bundle },
    });
    return camp;
  }

  async createCampFromExcel(imported: ImportedCampData): Promise<Camp> {
    const now = new Date().toISOString();
    const campId = makeId('camp');
    const camp: Camp = {
      id: campId,
      name: imported.campName,
      campCode: `${slugify(imported.campName) || campId}-${Math.floor(100 + Math.random() * 900)}`,
      joinCode: imported.joinCode || 'pdfiarna',
      campType: imported.campType,
      pricingCategory: imported.pricingCategory,
      locationMode: imported.campType === 'ski_touring' ? 'multi_location' : 'poiana_brasov',
      skiDays: imported.skiDays,
      status: 'active',
      pricing: imported.pricing,
      lifts: [...POIANA_BRASOV_DEFAULT_LIFTS],
      cashier: imported.cashier,
      instructorIds: imported.participants.filter((p) => p.isInstructor).map((p) => p.id),
      createdAt: now,
      updatedAt: now,
    };

    const groupNames = Array.from(
      new Set(
        imported.participants
          .filter((p) => !p.isInstructor && p.currentGroupName)
          .map((p) => p.currentGroupName as string),
      ),
    );
    const groups: SkiGroup[] = groupNames.map((gName, idx) => ({
      id: `grp-${idx + 1}`,
      name: `Grupa ${gName}`,
      instructorUid: imported.participants.find((p) => p.isInstructor && p.firstName.toLowerCase().includes(gName.toLowerCase()))?.id ?? `instr-${idx + 1}`,
      instructorName: gName,
      createdAt: now,
    }));

    const bundle: CampBundle = {
      camp,
      participants: imported.participants,
      groups,
      liftEvents: imported.liftEvents,
      payments: imported.payments,
      cards: imported.cards,
      cardTransactions: imported.cardTransactions,
      expenses: imported.expenses,
      alerts: [],
      auditLogs: [
        {
          id: makeId('aud'),
          actorUid: 'admin',
          actorName: 'Admin',
          actorRole: 'admin',
          action: 'CAMP_IMPORTED_EXCEL',
          entityType: 'camp',
          entityId: campId,
          after: {
            participants: imported.participants.filter((p) => !p.isInstructor).length,
            instructors: imported.participants.filter((p) => p.isInstructor).length,
            cards: imported.cards.length,
          },
          timestamp: now,
        },
      ],
    };

    this.persist({
      ...this.store,
      camps: { ...this.store.camps, [campId]: bundle },
    });
    return camp;
  }

  async updateCamp(campId: string, patch: Partial<Camp>, actorName: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    const prevStatus = bundle.camp.status;
    bundle.camp = { ...bundle.camp, ...patch, updatedAt: new Date().toISOString() };
    const action =
      patch.status && patch.status !== prevStatus
        ? `CAMP_STATUS_${patch.status.toUpperCase()}`
        : 'CAMP_UPDATED';
    this.appendAudit(bundle, action, 'camp', campId, actorName, { status: prevStatus }, patch);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async deleteCamp(campId: string): Promise<void> {
    const camps = { ...this.store.camps };
    delete camps[campId];
    this.persist({ ...this.store, camps });
  }

  async upsertParticipant(
    campId: string,
    participant: Participant,
    actorName: string,
  ): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    const normalized: Participant = {
      ...participant,
      emailNormalized: participant.email ? participant.email.trim().toLowerCase() : null,
    };
    const idx = bundle.participants.findIndex((p) => p.id === normalized.id);
    const prev = idx >= 0 ? bundle.participants[idx] : undefined;
    if (idx >= 0) {
      bundle.participants[idx] = normalized;
    } else {
      bundle.participants.push(normalized);
    }
    this.appendAudit(
      bundle,
      prev ? 'PARTICIPANT_UPDATED' : 'PARTICIPANT_ADDED',
      'participant',
      normalized.id,
      actorName,
      prev ? { deposit: prev.deposit, group: prev.currentGroupName, cat: prev.pricingCategoryOverride } : undefined,
      { deposit: normalized.deposit, group: normalized.currentGroupName, cat: normalized.pricingCategoryOverride },
    );
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async deleteParticipant(campId: string, participantId: string, actorName: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.participants = bundle.participants.filter((p) => p.id !== participantId);
    this.appendAudit(bundle, 'PARTICIPANT_DELETED', 'participant', participantId, actorName);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async upsertGroup(campId: string, group: SkiGroup): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    const idx = bundle.groups.findIndex((g) => g.id === group.id);
    if (idx >= 0) bundle.groups[idx] = group;
    else bundle.groups.push(group);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async addLiftEvents(campId: string, events: LiftEvent[], actorName: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.liftEvents = [...events, ...bundle.liftEvents];
    this.appendAudit(
      bundle,
      'LIFTS_ADDED',
      'liftEvent',
      events.map((e) => e.id).join(','),
      actorName,
      undefined,
      { count: events.length, lift: events[0]?.liftName, points: events[0]?.points },
    );
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async updateLiftEvent(
    campId: string,
    eventId: string,
    patch: Partial<LiftEvent>,
    actorName: string,
  ): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    const idx = bundle.liftEvents.findIndex((e) => e.id === eventId);
    if (idx < 0) return;
    const prev = bundle.liftEvents[idx];
    bundle.liftEvents[idx] = { ...prev, ...patch, updatedAt: new Date().toISOString() };
    this.appendAudit(
      bundle,
      patch.deleted ? 'LIFT_DELETED' : 'LIFT_EDITED',
      'liftEvent',
      eventId,
      actorName,
      { lift: prev.liftName, points: prev.points, cost: prev.directCostRon },
      patch,
    );
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async addPayment(campId: string, payment: Payment, actorName: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.payments = [payment, ...bundle.payments];
    this.appendAudit(bundle, 'PAYMENT_ADDED', 'payment', payment.id, actorName, undefined, {
      participantId: payment.participantId,
      amountRon: payment.amountRon,
      method: payment.method,
    });
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async deletePayment(campId: string, paymentId: string, actorName: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.payments = bundle.payments.filter((p) => p.id !== paymentId);
    this.appendAudit(bundle, 'PAYMENT_DELETED', 'payment', paymentId, actorName);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async upsertCard(campId: string, card: SkiCard, actorName: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    const idx = bundle.cards.findIndex((c) => c.id === card.id);
    if (idx >= 0) bundle.cards[idx] = card;
    else bundle.cards.push(card);
    this.appendAudit(bundle, 'CARD_UPDATED', 'card', card.id, actorName, undefined, {
      serial: card.serialNumber,
      afterReal: card.pointsAfterCampReal,
    });
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async deleteCard(campId: string, cardId: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.cards = bundle.cards.filter((c) => c.id !== cardId);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async addCardTransaction(campId: string, tx: CardTransaction): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.cardTransactions = [tx, ...bundle.cardTransactions];
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async deleteCardTransaction(campId: string, txId: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.cardTransactions = bundle.cardTransactions.filter((t) => t.id !== txId);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async addExpense(campId: string, expense: CampExpense): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.expenses = [expense, ...bundle.expenses];
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async deleteExpense(campId: string, expenseId: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.expenses = bundle.expenses.filter((e) => e.id !== expenseId);
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async addAlert(campId: string, alert: CampAlert): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.alerts = [alert, ...bundle.alerts];
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }

  async resolveAlert(campId: string, alertId: string): Promise<void> {
    const bundle = this.store.camps[campId];
    if (!bundle) return;
    bundle.alerts = bundle.alerts.map((a) =>
      a.id === alertId ? { ...a, status: 'resolved', resolvedAt: new Date().toISOString() } : a,
    );
    this.persist({ ...this.store, camps: { ...this.store.camps, [campId]: bundle } });
  }
}
