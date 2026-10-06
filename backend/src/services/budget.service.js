const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const quotaService = require('./quota.service');

function toDate(value) {
  if (!value) return null;
  if (value instanceof Date) return value;
  if (typeof value === 'string') return new Date(value);
  if (value.toDate) return value.toDate();
  return null;
}

function serializeBudget(data) {
  return {
    ...data,
    createdAt: toDate(data.createdAt)?.toISOString() || null,
    updatedAt: toDate(data.updatedAt)?.toISOString() || null,
  };
}

function isActiveBudget(data) {
  return String(data.status || 'active').toLowerCase() === 'active';
}

function validateBudget(data) {
  const limitAmount = Number(data.limitAmount);
  if (!data.userId || !data.category || !Number.isFinite(limitAmount) || limitAmount <= 0) {
    throw new AppError('Données budget invalides', 400, 'INVALID_BUDGET');
  }
  return limitAmount;
}

class BudgetService {
  async createBudget(data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const limitAmount = validateBudget(data);
    const budgetCollection = db.collection('users').doc(data.userId).collection('budgets');
    const budgetRef = data.id ? budgetCollection.doc(data.id) : budgetCollection.doc();
    const payload = { id: data.id || null, category: data.category, limitAmount, status: 'active' };
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'budget.create', payload, needsBudgetQuota: true, now: now.toDate() });
      if (context.replay) { outcome = { replayed: true, value: context.result }; return; }

      const budgetQuery = db.collection('users').doc(data.userId).collection('budgets');
      const budgetSnapshot = await transaction.get(budgetQuery);
      const activeCount = budgetSnapshot.docs.filter((doc) => isActiveBudget(doc.data())).length;
      quotaService.assertBudgetQuota(context, activeCount);

      const record = { id: budgetRef.id, userId: data.userId, category: data.category, limitAmount, status: 'active', createdAt: now, updatedAt: now };
      const result = serializeBudget(record);
      transaction.create(budgetRef, record);
      transaction.set(context.budgetQuotaRef, { activeBudgets: activeCount + 1, updatedAt: now }, { merge: true });
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async updateBudget(data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const limitAmount = validateBudget(data);
    let outcome;
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'budget.update', payload: { id: data.id, category: data.category, limitAmount, status: data.status || 'active' }, now: now.toDate() });
      if (context.replay) { outcome = { replayed: true, value: context.result }; return; }
      const ref = db.collection('users').doc(data.userId).collection('budgets').doc(data.id);
      const existing = await transaction.get(ref);
      if (!existing.exists || existing.data().userId !== data.userId) throw new AppError('Budget introuvable', 404, 'BUDGET_NOT_FOUND');
      const previous = existing.data();
      const previousActive = isActiveBudget(previous);
      const nextStatus = String(data.status || previous.status || 'active').toLowerCase();
      if (!['active', 'archived'].includes(nextStatus)) throw new AppError('Statut budget invalide', 400, 'INVALID_BUDGET_STATUS');
      let activeCount = null;
      if (!previousActive && nextStatus === 'active') {
        const snapshot = await transaction.get(db.collection('users').doc(data.userId).collection('budgets'));
        activeCount = snapshot.docs.filter((doc) => isActiveBudget(doc.data()) && doc.id !== data.id).length;
        quotaService.assertBudgetQuota(context, activeCount);
      } else if (previousActive && nextStatus === 'archived') {
        const snapshot = await transaction.get(db.collection('users').doc(data.userId).collection('budgets'));
        activeCount = snapshot.docs.filter((doc) => isActiveBudget(doc.data()) && doc.id !== data.id).length;
      }
      const record = { ...previous, id: data.id, userId: data.userId, category: data.category, limitAmount, status: nextStatus, createdAt: previous.createdAt, updatedAt: now };
      const result = serializeBudget(record);
      transaction.update(ref, record);
      if (activeCount !== null) transaction.set(context.budgetQuotaRef, { activeBudgets: nextStatus === 'active' ? activeCount + 1 : activeCount, updatedAt: now }, { merge: true });
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async deleteBudget(data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    let outcome;
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'budget.delete', payload: { id: data.id }, needsBudgetQuota: true, now: now.toDate() });
      if (context.replay) { outcome = { replayed: true, value: context.result }; return; }
      const ref = db.collection('users').doc(data.userId).collection('budgets').doc(data.id);
      const existing = await transaction.get(ref);
      if (!existing.exists || existing.data().userId !== data.userId) throw new AppError('Budget introuvable', 404, 'BUDGET_NOT_FOUND');
      const snapshot = await transaction.get(db.collection('users').doc(data.userId).collection('budgets'));
      const activeCount = snapshot.docs.filter((doc) => isActiveBudget(doc.data()) && doc.id !== data.id).length;
      const result = { id: data.id, deleted: true };
      transaction.delete(ref);
      transaction.set(context.budgetQuotaRef, { activeBudgets: activeCount, updatedAt: now }, { merge: true });
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }
}

module.exports = new BudgetService();
