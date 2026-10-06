const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');

const PLAN_FIELDS = [
  'title',
  'description',
  'amount',
  'category',
  'source',
  'type',
  'frequency',
  'startDate',
  'endType',
  'endAfterCount',
  'endDate',
  'daysOfWeek',
  'dayOfMonth',
  'isEnabled',
];

function toTimestamp(value, field) {
  if (value instanceof admin.firestore.Timestamp) return value;
  if (value instanceof Date) return admin.firestore.Timestamp.fromDate(value);
  if (typeof value === 'string' && !Number.isNaN(Date.parse(value))) {
    return admin.firestore.Timestamp.fromDate(new Date(value));
  }
  throw new AppError(`Date invalide: ${field}`, 400, 'INVALID_RECURRING_DATE');
}

function serialize(data) {
  return {
    ...data,
    startDate: data.startDate?.toDate?.().toISOString() || data.startDate,
    endDate: data.endDate?.toDate?.().toISOString() || data.endDate || null,
    lastExecutedAt:
      data.lastExecutedAt?.toDate?.().toISOString() || data.lastExecutedAt,
    createdAt: data.createdAt?.toDate?.().toISOString() || data.createdAt,
    updatedAt: data.updatedAt?.toDate?.().toISOString() || data.updatedAt,
  };
}

function validatePlan(data) {
  const amount = Number(data.amount);
  if (!data.title || !data.category || !data.type || !data.frequency) {
    throw new AppError('Métadonnées de récurrence incomplètes', 400, 'INVALID_RECURRING');
  }
  if (!Number.isFinite(amount) || amount <= 0) {
    throw new AppError('Montant de récurrence invalide', 400, 'INVALID_RECURRING_AMOUNT');
  }
  return {
    title: String(data.title),
    description: String(data.description || ''),
    amount,
    category: String(data.category),
    source: data.source == null ? null : String(data.source),
    type: String(data.type),
    frequency: String(data.frequency),
    startDate: toTimestamp(data.startDate, 'startDate'),
    endType: String(data.endType || 'never'),
    endAfterCount: data.endAfterCount == null ? null : Number(data.endAfterCount),
    endDate: data.endDate == null ? null : toTimestamp(data.endDate, 'endDate'),
    daysOfWeek: Array.isArray(data.daysOfWeek) ? data.daysOfWeek.map(Number) : null,
    dayOfMonth: data.dayOfMonth == null ? null : Number(data.dayOfMonth),
    isEnabled: data.isEnabled !== false,
  };
}

class RecurringTransactionService {
  _collection(userId) {
    return getDb().collection('users').doc(userId).collection('recurring_transactions');
  }

  async _ownedDocument(userId, id) {
    const ref = this._collection(userId).doc(id);
    const snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?.userId !== userId) {
      throw new AppError('Récurrence introuvable', 404, 'RECURRING_NOT_FOUND');
    }
    return { ref, data: snapshot.data() };
  }

  async create(userId, data) {
    const now = admin.firestore.Timestamp.now();
    const plan = validatePlan(data);
    const ref = data.id ? this._collection(userId).doc(String(data.id)) : this._collection(userId).doc();
    const remainingCount = plan.endType === 'afterCount' ? plan.endAfterCount : null;
    const record = {
      id: ref.id,
      userId,
      ...plan,
      remainingCount,
      lastExecutedAt: now,
      createdAt: now,
      updatedAt: now,
    };
    await ref.create(record);
    return serialize(record);
  }

  async update(userId, id, data) {
    const { ref, data: existing } = await this._ownedDocument(userId, id);
    const plan = validatePlan(data);
    const now = admin.firestore.Timestamp.now();
    const record = { ...plan, updatedAt: now };
    await ref.update(record);
    return serialize({ ...existing, ...record, id, userId });
  }

  async remove(userId, id) {
    const { ref } = await this._ownedDocument(userId, id);
    await ref.delete();
    return { id, deleted: true };
  }

  async markExecuted(userId, id, remainingCount) {
    const { ref, data: existing } = await this._ownedDocument(userId, id);
    const nextRemainingCount = remainingCount == null ? null : Number(remainingCount);
    if (nextRemainingCount != null && (!Number.isInteger(nextRemainingCount) || nextRemainingCount < 0)) {
      throw new AppError('Compteur de récurrence invalide', 400, 'INVALID_RECURRING_COUNT');
    }
    const now = admin.firestore.Timestamp.now();
    const record = { lastExecutedAt: now, remainingCount: nextRemainingCount, updatedAt: now };
    await ref.update(record);
    return serialize({ ...existing, ...record, id, userId });
  }
}

module.exports = new RecurringTransactionService();
