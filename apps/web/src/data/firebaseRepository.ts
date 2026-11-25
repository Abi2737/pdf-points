import { initializeApp, getApps } from 'firebase/app';
import {
  collection,
  connectFirestoreEmulator,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  initializeFirestore,
  persistentLocalCache,
  persistentMultipleTabManager,
  setDoc,
  updateDoc,
  writeBatch,
  type Firestore,
} from 'firebase/firestore';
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

/**
 * Firebase Firestore implementation of CampDataRepository.
 * Strictly isolated here so swapping to a NAS Docker REST API later requires zero UI changes.
 */
export class FirebaseCampRepository implements CampDataRepository {
  readonly backendName = 'firebase' as const;
  private db: Firestore;
  private listeners = new Set<() => void>();

  constructor() {
    const app =
      getApps()[0] ??
      initializeApp({
        apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'demo-api-key',
        authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'pdf-points-de6d9.firebaseapp.com',
        projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'pdf-points-de6d9',
        storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'pdf-points-de6d9.appspot.com',
        messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '896323058310',
        appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:896323058310:web:a146a2d23c2dc95631af07',
      });

    this.db = initializeFirestore(app, {
      localCache: persistentLocalCache({
        tabManager: persistentMultipleTabManager(),
      }),
    });

    if (import.meta.env.VITE_USE_EMULATOR === 'true') {
      connectFirestoreEmulator(this.db, '127.0.0.1', 8080);
    }
  }

  private notify(): void {
    for (const l of this.listeners) l();
  }

  subscribe(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  async listSeasons(): Promise<SeasonCatalog[]> {
    const snap = await getDocs(collection(this.db, 'seasons'));
    return snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<SeasonCatalog, 'id'>) }));
  }

  async saveSeason(season: SeasonCatalog): Promise<void> {
    await setDoc(doc(this.db, 'seasons', season.id), season);
    this.notify();
  }

  async listCamps(): Promise<Camp[]> {
    const snap = await getDocs(collection(this.db, 'camps'));
    return snap.docs
      .map((d) => ({ id: d.id, ...(d.data() as Omit<Camp, 'id'>) }))
      .sort((a, b) => (b.skiDays[0] ?? '').localeCompare(a.skiDays[0] ?? ''));
  }

  async getCampBundle(campId: string): Promise<CampBundle | null> {
    const campSnap = await getDoc(doc(this.db, 'camps', campId));
    if (!campSnap.exists()) return null;
    const camp = { id: campSnap.id, ...(campSnap.data() as Omit<Camp, 'id'>) };

    const [parts, groups, lifts, pays, cards, txs, exps, alerts, audits] = await Promise.all([
      getDocs(collection(this.db, 'camps', campId, 'participants')),
      getDocs(collection(this.db, 'camps', campId, 'groups')),
      getDocs(collection(this.db, 'camps', campId, 'liftEvents')),
      getDocs(collection(this.db, 'camps', campId, 'payments')),
      getDocs(collection(this.db, 'camps', campId, 'cards')),
      getDocs(collection(this.db, 'camps', campId, 'cardTransactions')),
      getDocs(collection(this.db, 'camps', campId, 'expenses')),
      getDocs(collection(this.db, 'camps', campId, 'alerts')),
      getDocs(collection(this.db, 'camps', campId, 'auditLogs')),
    ]);

    return {
      camp,
      participants: parts.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<Participant, 'id'>) })),
      groups: groups.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<SkiGroup, 'id'>) })),
      liftEvents: lifts.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<LiftEvent, 'id'>) })),
      payments: pays.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<Payment, 'id'>) })),
      cards: cards.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<SkiCard, 'id'>) })),
      cardTransactions: txs.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<CardTransaction, 'id'>) })),
      expenses: exps.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<CampExpense, 'id'>) })),
      alerts: alerts.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<CampAlert, 'id'>) })),
      auditLogs: audits.docs
        .map((d) => ({ id: d.id, ...(d.data() as Omit<AuditLogEntry, 'id'>) }))
        .sort((a, b) => b.timestamp.localeCompare(a.timestamp)),
    };
  }

  async createCamp(camp: Camp): Promise<Camp> {
    await setDoc(doc(this.db, 'camps', camp.id), camp);
    this.notify();
    return camp;
  }

  async createCampFromExcel(imported: ImportedCampData): Promise<Camp> {
    const now = new Date().toISOString();
    const campId = `camp-${crypto.randomUUID().slice(0, 8)}`;
    const camp: Camp = {
      id: campId,
      name: imported.campName,
      campCode: `${imported.campName.toLowerCase().replace(/[^a-z0-9]+/g, '-').slice(0, 24)}-${Math.floor(100 + Math.random() * 900)}`,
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

    await setDoc(doc(this.db, 'camps', campId), camp);

    const batch = writeBatch(this.db);
    for (const p of imported.participants) {
      batch.set(doc(this.db, 'camps', campId, 'participants', p.id), p);
    }
    for (const e of imported.liftEvents) {
      batch.set(doc(this.db, 'camps', campId, 'liftEvents', e.id), e);
    }
    for (const pay of imported.payments) {
      batch.set(doc(this.db, 'camps', campId, 'payments', pay.id), pay);
    }
    for (const card of imported.cards) {
      batch.set(doc(this.db, 'camps', campId, 'cards', card.id), card);
    }
    for (const tx of imported.cardTransactions) {
      batch.set(doc(this.db, 'camps', campId, 'cardTransactions', tx.id), tx);
    }
    for (const exp of imported.expenses) {
      batch.set(doc(this.db, 'camps', campId, 'expenses', exp.id), exp);
    }
    await batch.commit();
    this.notify();
    return camp;
  }

  async updateCamp(campId: string, patch: Partial<Camp>, actorName: string): Promise<void> {
    await updateDoc(doc(this.db, 'camps', campId), { ...patch, updatedAt: new Date().toISOString() });
    await this.writeAudit(campId, 'CAMP_UPDATED', 'camp', campId, actorName, patch);
    this.notify();
  }

  async deleteCamp(campId: string): Promise<void> {
    await deleteDoc(doc(this.db, 'camps', campId));
    this.notify();
  }

  async upsertParticipant(campId: string, participant: Participant, actorName: string): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'participants', participant.id), {
      ...participant,
      emailNormalized: participant.email ? participant.email.trim().toLowerCase() : null,
    });
    await this.writeAudit(campId, 'PARTICIPANT_UPSERTED', 'participant', participant.id, actorName);
    this.notify();
  }

  async deleteParticipant(campId: string, participantId: string, actorName: string): Promise<void> {
    await deleteDoc(doc(this.db, 'camps', campId, 'participants', participantId));
    await this.writeAudit(campId, 'PARTICIPANT_DELETED', 'participant', participantId, actorName);
    this.notify();
  }

  async upsertGroup(campId: string, group: SkiGroup): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'groups', group.id), group);
    this.notify();
  }

  async addLiftEvents(campId: string, events: LiftEvent[], actorName: string): Promise<void> {
    const batch = writeBatch(this.db);
    for (const ev of events) {
      batch.set(doc(this.db, 'camps', campId, 'liftEvents', ev.id), ev);
    }
    await batch.commit();
    await this.writeAudit(campId, 'LIFTS_ADDED', 'liftEvent', events[0]?.id ?? 'batch', actorName, { count: events.length });
    this.notify();
  }

  async updateLiftEvent(campId: string, eventId: string, patch: Partial<LiftEvent>, actorName: string): Promise<void> {
    await updateDoc(doc(this.db, 'camps', campId, 'liftEvents', eventId), {
      ...patch,
      updatedAt: new Date().toISOString(),
    });
    await this.writeAudit(campId, patch.deleted ? 'LIFT_DELETED' : 'LIFT_EDITED', 'liftEvent', eventId, actorName, patch);
    this.notify();
  }

  async addPayment(campId: string, payment: Payment, actorName: string): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'payments', payment.id), payment);
    await this.writeAudit(campId, 'PAYMENT_ADDED', 'payment', payment.id, actorName, { amountRon: payment.amountRon });
    this.notify();
  }

  async deletePayment(campId: string, paymentId: string, actorName: string): Promise<void> {
    await deleteDoc(doc(this.db, 'camps', campId, 'payments', paymentId));
    await this.writeAudit(campId, 'PAYMENT_DELETED', 'payment', paymentId, actorName);
    this.notify();
  }

  async upsertCard(campId: string, card: SkiCard, actorName: string): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'cards', card.id), card);
    await this.writeAudit(campId, 'CARD_UPSERTED', 'card', card.id, actorName);
    this.notify();
  }

  async deleteCard(campId: string, cardId: string): Promise<void> {
    await deleteDoc(doc(this.db, 'camps', campId, 'cards', cardId));
    this.notify();
  }

  async addCardTransaction(campId: string, tx: CardTransaction): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'cardTransactions', tx.id), tx);
    this.notify();
  }

  async deleteCardTransaction(campId: string, txId: string): Promise<void> {
    await deleteDoc(doc(this.db, 'camps', campId, 'cardTransactions', txId));
    this.notify();
  }

  async addExpense(campId: string, expense: CampExpense): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'expenses', expense.id), expense);
    this.notify();
  }

  async deleteExpense(campId: string, expenseId: string): Promise<void> {
    await deleteDoc(doc(this.db, 'camps', campId, 'expenses', expenseId));
    this.notify();
  }

  async addAlert(campId: string, alert: CampAlert): Promise<void> {
    await setDoc(doc(this.db, 'camps', campId, 'alerts', alert.id), alert);
    this.notify();
  }

  async resolveAlert(campId: string, alertId: string): Promise<void> {
    await updateDoc(doc(this.db, 'camps', campId, 'alerts', alertId), {
      status: 'resolved',
      resolvedAt: new Date().toISOString(),
    });
    this.notify();
  }

  private async writeAudit(
    campId: string,
    action: string,
    entityType: string,
    entityId: string,
    actorName: string,
    after?: unknown,
  ): Promise<void> {
    const id = `aud-${crypto.randomUUID().slice(0, 8)}`;
    const entry: AuditLogEntry = {
      id,
      actorUid: actorName.toLowerCase().replace(/\s+/g, '-'),
      actorName,
      actorRole: actorName === 'Admin' ? 'admin' : 'instructor',
      action,
      entityType,
      entityId,
      after,
      timestamp: new Date().toISOString(),
    };
    await setDoc(doc(this.db, 'camps', campId, 'auditLogs', id), entry);
  }
}
