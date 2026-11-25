import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { createHash, createHmac, randomInt, timingSafeEqual } from 'node:crypto';
import { calculateCampFinancialReport } from '@pdf-points/shared';
import type {
  Camp,
  CampExpense,
  CardTransaction,
  LiftEvent,
  Participant,
  Payment,
  SkiCard,
} from '@pdf-points/shared';

initializeApp();
const db = getFirestore();

const PORTAL_TOKEN_SECRET =
  process.env.PORTAL_TOKEN_SECRET ?? 'dev-only-insecure-secret-change-in-prod';
const EMAIL_PROVIDER = process.env.EMAIL_PROVIDER ?? 'mock';
const OTP_TTL_MS = 10 * 60 * 1000;
const SESSION_TTL_MS = 7 * 24 * 60 * 60 * 1000;

function sha256(value: string): string {
  return createHash('sha256').update(value).digest('hex');
}

function signPortalSession(payload: {
  campId: string;
  participantIds: string[];
  emailNormalized: string;
  exp: number;
}): string {
  const body = Buffer.from(JSON.stringify(payload)).toString('base64url');
  const sig = createHmac('sha256', PORTAL_TOKEN_SECRET).update(body).digest('base64url');
  return `${body}.${sig}`;
}

function verifyPortalSession(token: string): {
  campId: string;
  participantIds: string[];
  emailNormalized: string;
  exp: number;
} {
  const parts = token.split('.');
  if (parts.length !== 2) throw new HttpsError('unauthenticated', 'Invalid session token.');
  const [body, sig] = parts;
  const expected = createHmac('sha256', PORTAL_TOKEN_SECRET).update(body).digest('base64url');
  const sigBuf = Buffer.from(sig);
  const expBuf = Buffer.from(expected);
  if (sigBuf.length !== expBuf.length || !timingSafeEqual(sigBuf, expBuf)) {
    throw new HttpsError('unauthenticated', 'Invalid session signature.');
  }
  const parsed = JSON.parse(Buffer.from(body, 'base64url').toString('utf8'));
  if (!parsed.exp || Date.now() > parsed.exp) {
    throw new HttpsError('unauthenticated', 'Session expired.');
  }
  return parsed;
}

/**
 * Step 1 of Participant Portal login: sends a 6-digit Email OTP (mocked in dev).
 * Always returns a generic success payload to prevent email enumeration.
 */
export const sendParticipantEmailOtp = onCall(async (request) => {
  const campCode = String(request.data?.campCode ?? '').trim().toLowerCase();
  const emailNormalized = String(request.data?.email ?? '').trim().toLowerCase();
  if (!campCode || !emailNormalized || !emailNormalized.includes('@')) {
    throw new HttpsError('invalid-argument', 'campCode and valid email are required.');
  }

  const campSnap = await db.collection('camps').where('campCode', '==', campCode).limit(1).get();
  if (campSnap.empty) {
    return { sent: true };
  }
  const campDoc = campSnap.docs[0];
  const partSnap = await campDoc.ref
    .collection('participants')
    .where('emailNormalized', '==', emailNormalized)
    .get();

  if (partSnap.empty) {
    return { sent: true };
  }

  const code = String(randomInt(100000, 999999));
  const challengeId = sha256(`${campDoc.id}::${emailNormalized}`);
  await db.collection('portalOtpChallenges').doc(challengeId).set({
    campId: campDoc.id,
    emailNormalized,
    participantIds: partSnap.docs.map((d) => d.id),
    codeHash: sha256(code),
    attempts: 0,
    expiresAt: Date.now() + OTP_TTL_MS,
    createdAt: Date.now(),
  });

  if (EMAIL_PROVIDER === 'mock') {
    console.info(`[DEV MOCK OTP] Camp=${campCode} Email=${emailNormalized} Code=${code}`);
    return { sent: true, devMockOtp: code };
  }

  // Production Resend/Brevo integration wired in Phase 5
  return { sent: true };
});

/**
 * Step 2 of Participant Portal login: verifies the 6-digit OTP and returns a scoped session token.
 */
export const verifyParticipantEmailOtp = onCall(async (request) => {
  const campCode = String(request.data?.campCode ?? '').trim().toLowerCase();
  const emailNormalized = String(request.data?.email ?? '').trim().toLowerCase();
  const code = String(request.data?.code ?? '').trim();

  if (!campCode || !emailNormalized || code.length !== 6) {
    throw new HttpsError('invalid-argument', 'Invalid OTP input.');
  }

  const campSnap = await db.collection('camps').where('campCode', '==', campCode).limit(1).get();
  if (campSnap.empty) {
    throw new HttpsError('permission-denied', 'Invalid or expired code.');
  }

  const campId = campSnap.docs[0].id;
  const challengeId = sha256(`${campId}::${emailNormalized}`);
  const challengeRef = db.collection('portalOtpChallenges').doc(challengeId);
  const challengeSnap = await challengeRef.get();

  if (!challengeSnap.exists) {
    throw new HttpsError('permission-denied', 'Invalid or expired code.');
  }
  const challenge = challengeSnap.data()!;
  if (Date.now() > challenge.expiresAt || challenge.attempts >= 5) {
    await challengeRef.delete();
    throw new HttpsError('permission-denied', 'OTP expired or too many attempts.');
  }

  if (sha256(code) !== challenge.codeHash) {
    await challengeRef.update({ attempts: (challenge.attempts ?? 0) + 1 });
    throw new HttpsError('permission-denied', 'Invalid code.');
  }

  await challengeRef.delete();

  const token = signPortalSession({
    campId,
    participantIds: challenge.participantIds as string[],
    emailNormalized,
    exp: Date.now() + SESSION_TTL_MS,
  });

  return { token, campId, participantIds: challenge.participantIds };
});

/**
 * Returns strictly scoped data for the authenticated participant(s) under that email
 * (supports parents with multiple kids under one email while blocking all other participants).
 */
export const getParticipantPortalSummary = onCall(async (request) => {
  const token = String(request.data?.token ?? '');
  const session = verifyPortalSession(token);
  const campRef = db.collection('camps').doc(session.campId);
  const campSnap = await campRef.get();
  if (!campSnap.exists) {
    throw new HttpsError('not-found', 'Camp not found.');
  }
  const camp = { id: campSnap.id, ...(campSnap.data() as Omit<Camp, 'id'>) };

  const scopedParticipants: Participant[] = [];
  const scopedLifts: LiftEvent[] = [];
  const scopedPayments: Payment[] = [];

  for (const pid of session.participantIds) {
    const pSnap = await campRef.collection('participants').doc(pid).get();
    if (!pSnap.exists) continue;
    scopedParticipants.push({ id: pSnap.id, ...(pSnap.data() as Omit<Participant, 'id'>) });

    const liftsSnap = await campRef
      .collection('liftEvents')
      .where('personId', '==', pid)
      .orderBy('timestamp', 'desc')
      .get();
    for (const d of liftsSnap.docs) {
      scopedLifts.push({ id: d.id, ...(d.data() as Omit<LiftEvent, 'id'>) });
    }

    const paySnap = await campRef
      .collection('payments')
      .where('participantId', '==', pid)
      .orderBy('createdAt', 'desc')
      .get();
    for (const d of paySnap.docs) {
      scopedPayments.push({ id: d.id, ...(d.data() as Omit<Payment, 'id'>) });
    }
  }

  const report = calculateCampFinancialReport({
    camp,
    participants: scopedParticipants,
    liftEvents: scopedLifts,
    payments: scopedPayments,
    cards: [] as SkiCard[],
    cardTransactions: [] as CardTransaction[],
    expenses: [] as CampExpense[],
  });

  return {
    camp: {
      id: camp.id,
      name: camp.name,
      campType: camp.campType,
      skiDays: camp.skiDays,
      status: camp.status,
    },
    participants: report.participants,
    lifts: scopedLifts.filter((l) => !l.deleted),
    payments: scopedPayments,
  };
});
