const crypto = require('crypto');
const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');

const FREE_TRANSACTION_LIMIT = 10;
const FREE_ACTIVE_BUDGET_LIMIT = 2;

function toDate(value) {
  if (!value) return null;
  if (value instanceof Date) return value;
  if (typeof value === 'string') {
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? null : date;
  }
  if (typeof value.toDate === 'function') return value.toDate();
  if (typeof value._seconds === 'number') return new Date(value._seconds * 1000);
  return null;
}

function effectiveSubscription(subscriptions, now = new Date()) {
  const active = subscriptions
    .map((subscription) => ({
      ...subscription,
      status: String(subscription.status || 'expired').toLowerCase(),
      tier: String(subscription.tier || 'free').toLowerCase(),
    }))
    .filter((subscription) => {
      const status = subscription.status;
      const endDate = toDate(subscription.endDate);
      return ['active', 'trial'].includes(status)
        && (!endDate || endDate > now);
    })
    .sort((left, right) => {
      const leftDate = toDate(left.createdAt)?.getTime() || 0;
      const rightDate = toDate(right.createdAt)?.getTime() || 0;
      return rightDate - leftDate;
    });

  const current = active[0] || null;
  return {
    tier: current?.tier || 'free',
    status: current?.status || 'free',
    isPremium: current?.tier === 'premium' || current?.tier === 'enterprise',
    subscription: current,
  };
}

function periodKey(now = new Date()) {
  const year = now.getUTCFullYear();
  const month = String(now.getUTCMonth() + 1).padStart(2, '0');
  return `${year}-${month}`;
}

const TEMPORAL_PAYLOAD_KEYS = new Set(['date', 'transactionDate', 'createdAt', 'updatedAt']);

function canonicalTemporalValue(value) {
  if (value == null) return value;
  if (value instanceof Date) return value.toISOString();
  if (typeof value.toDate === 'function') return value.toDate().toISOString();
  if (typeof value._seconds === 'number') {
    const milliseconds = value._seconds * 1000 + Math.floor((value._nanoseconds || 0) / 1e6);
    return new Date(milliseconds).toISOString();
  }
  if (typeof value === 'string') {
    const parsed = new Date(value);
    if (!Number.isNaN(parsed.getTime())) return parsed.toISOString();
  }
  return value;
}

/**
 * Firestore/Express serializes timestamps at millisecond precision. Normalize
 * only known temporal payload fields to that same precision before hashing;
 * all other payload values remain strict and significant for idempotency.
 */
function canonicalizeForFingerprint(value, key = null) {
  if (TEMPORAL_PAYLOAD_KEYS.has(key)) return canonicalTemporalValue(value);
  if (Array.isArray(value)) return value.map((item) => canonicalizeForFingerprint(item));
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.entries(value).map(([childKey, childValue]) => [
        childKey,
        canonicalizeForFingerprint(childValue, childKey),
      ]),
    );
  }
  return value;
}

function stableStringify(value) {
  if (value === null || typeof value !== 'object') return JSON.stringify(value);
  if (Array.isArray(value)) return `[${value.map(stableStringify).join(',')}]`;
  return `{${Object.keys(value).sort().map((key) => `${JSON.stringify(key)}:${stableStringify(value[key])}`).join(',')}}`;
}

function payloadFingerprint(payload) {
  return crypto
    .createHash('sha256')
    .update(stableStringify(canonicalizeForFingerprint(payload)))
    .digest('hex');
}

function operationDocumentId(idempotencyKey) {
  return crypto.createHash('sha256').update(String(idempotencyKey)).digest('hex');
}

function requireIdempotencyKey(value) {
  const key = String(value || '').trim();
  if (!key || key.length > 200) {
    throw new AppError('Une clé d’idempotence est requise', 400, 'IDEMPOTENCY_KEY_REQUIRED');
  }
  return key;
}

function operationReference(db, idempotencyKey) {
  return db.collection('quotaOperations').doc(operationDocumentId(idempotencyKey));
}

function assertIdempotency(existing, { userId, operation, fingerprint }) {
  if (!existing.exists) return { replay: false };
  const data = existing.data();
  if (data.userId !== userId || data.operation !== operation || data.fingerprint !== fingerprint) {
    throw new AppError(
      'La clé d’idempotence est déjà associée à une autre opération',
      409,
      'IDEMPOTENCY_KEY_CONFLICT',
    );
  }
  return { replay: true, result: data.result };
}

async function loadMutationContext(transaction, {
  db = getDb(),
  userId,
  idempotencyKey,
  operation,
  payload,
  needsTransactionQuota = false,
  needsBudgetQuota = false,
  now = new Date(),
}) {
  const key = requireIdempotencyKey(idempotencyKey);
  const fingerprint = payloadFingerprint(payload);
  const operationRef = operationReference(db, key);
  const userRef = db.collection('users').doc(userId);
  const subscriptionsQuery = db.collection('subscriptions').where('userId', '==', userId);
  const transactionQuotaRef = db.collection('users').doc(userId).collection('quotaPeriods').doc(periodKey(now));
  const budgetQuotaRef = db.collection('users').doc(userId).collection('quotaState').doc('current');

  const operationDoc = await transaction.get(operationRef);
  const idempotency = assertIdempotency(operationDoc, { userId, operation, fingerprint });
  if (idempotency.replay) return { key, fingerprint, operationRef, ...idempotency };

  const userDoc = await transaction.get(userRef);
  if (!userDoc.exists) throw new AppError('Profil utilisateur introuvable', 403, 'USER_PROFILE_REQUIRED');
  const user = userDoc.data();
  if (user.isActive === false || ['suspended', 'inactive', 'deleted'].includes(String(user.status || '').toLowerCase())) {
    throw new AppError('Compte suspendu ou inactif', 403, 'ACCOUNT_INACTIVE');
  }

  const subscriptionsSnapshot = await transaction.get(subscriptionsQuery);
  const entitlement = effectiveSubscription(
    subscriptionsSnapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() })),
    now,
  );

  let transactionQuotaDoc = null;
  let budgetQuotaDoc = null;
  if (needsTransactionQuota) transactionQuotaDoc = await transaction.get(transactionQuotaRef);
  if (needsBudgetQuota) budgetQuotaDoc = await transaction.get(budgetQuotaRef);

  return {
    key,
    fingerprint,
    operationRef,
    operation,
    userId,
    transactionQuotaRef,
    budgetQuotaRef,
    transactionQuotaDoc,
    budgetQuotaDoc,
    entitlement,
    user,
    replay: false,
  };
}

function assertTransactionQuota(context) {
  if (context.entitlement.isPremium) return;
  const used = Number(context.transactionQuotaDoc?.exists
    ? context.transactionQuotaDoc.data().transactionCreates || 0
    : 0);
  if (used >= FREE_TRANSACTION_LIMIT) {
    throw new AppError('La limite mensuelle de 10 transactions est atteinte', 409, 'TRANSACTION_QUOTA_EXCEEDED');
  }
}

function assertBudgetQuota(context, activeBudgetCount) {
  if (context.entitlement.isPremium) return;
  if (activeBudgetCount >= FREE_ACTIVE_BUDGET_LIMIT) {
    throw new AppError('La limite de 2 budgets actifs est atteinte', 409, 'ACTIVE_BUDGET_QUOTA_EXCEEDED');
  }
}

function recordOperation(transaction, context, result, now = admin.firestore.Timestamp.now()) {
  transaction.create(context.operationRef, {
    userId: context.userId,
    operation: context.operation,
    fingerprint: context.fingerprint,
    result,
    createdAt: now,
  });
}

module.exports = {
  FREE_TRANSACTION_LIMIT,
  FREE_ACTIVE_BUDGET_LIMIT,
  effectiveSubscription,
  periodKey,
  canonicalizeForFingerprint,
  payloadFingerprint,
  operationDocumentId,
  operationReference,
  assertIdempotency,
  requireIdempotencyKey,
  loadMutationContext,
  assertTransactionQuota,
  assertBudgetQuota,
  recordOperation,
};
