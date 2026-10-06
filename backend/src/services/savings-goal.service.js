const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const quotaService = require('./quota.service');

function toDate(value) {
  if (!value) return null;
  if (value instanceof Date) return value;
  if (typeof value === 'string') {
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? null : date;
  }
  if (value.toDate && typeof value.toDate === 'function') return value.toDate();
  if (typeof value._seconds === 'number') return new Date(value._seconds * 1000);
  return null;
}

function timestamp(value, fallback) {
  const date = toDate(value) || fallback.toDate();
  return admin.firestore.Timestamp.fromDate(date);
}

function serializeGoal(data) {
  const result = { ...data };
  for (const key of ['deadline', 'createdAt', 'updatedAt']) {
    if (result[key]) result[key] = toDate(result[key])?.toISOString() || null;
  }
  return result;
}

function sourceIsMobileMoney(sourceType) {
  return String(sourceType || '').toLowerCase() === 'mobilemoney';
}

function goalCollection(db, userId) {
  return db.collection('users').doc(userId).collection('savings_goals');
}

function accountRef(db, userId, sourceType, accountId) {
  const collection = sourceIsMobileMoney(sourceType) ? 'mobileMoneyAccounts' : 'accounts';
  return db.collection('users').doc(userId).collection(collection).doc(accountId);
}

function ledgerRef(db, userId, sourceType, contributionId) {
  const id = `savings_${contributionId}`;
  if (sourceIsMobileMoney(sourceType)) {
    return db.collection('users').doc(userId).collection('mobileMoneyTransactions').doc(id);
  }
  return db.collection('transactions').doc(id);
}

function validateGoalInput(data) {
  const targetAmount = Number(data.targetAmount);
  if (!data.name || !Number.isFinite(targetAmount) || targetAmount <= 0) {
    throw new AppError('Données objectif invalides', 400, 'INVALID_SAVINGS_GOAL');
  }
  const deadline = toDate(data.deadline);
  if (!deadline) throw new AppError('Date limite invalide', 400, 'INVALID_SAVINGS_GOAL');
  return { targetAmount, deadline };
}

function metadata({ userId, goalId, sourceAccountId, sourceType, amount }) {
  return { userId, goalId, sourceAccountId, sourceType, amount };
}

function metadataMatches(value, expected) {
  if (!value || typeof value !== 'object') return false;
  return value.userId === expected.userId &&
    value.goalId === expected.goalId &&
    value.sourceAccountId === expected.sourceAccountId &&
    value.sourceType === expected.sourceType &&
    Number(value.amount) === Number(expected.amount);
}

function incrementTransactionQuota(transaction, context, now) {
  if (!context.entitlement.isPremium) {
    transaction.set(context.transactionQuotaRef, {
      transactionCreates: admin.firestore.FieldValue.increment(1),
      updatedAt: now,
    }, { merge: true });
  }
}

class SavingsGoalService {
  async createGoal(userId, data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const { targetAmount, deadline } = validateGoalInput(data);
    const collection = goalCollection(db, userId);
    const ref = data.id ? collection.doc(String(data.id)) : collection.doc();
    const payload = {
      id: ref.id,
      name: data.name,
      description: data.description || '',
      targetAmount,
      deadline: deadline.toISOString(),
      sourceAccountIds: Array.isArray(data.sourceAccountIds) ? data.sourceAccountIds : [],
      targetAccountId: data.targetAccountId || null,
    };
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'savings_goal.create',
        payload,
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }
      const existing = await transaction.get(ref);
      if (existing.exists) throw new AppError('Objectif déjà existant', 409, 'SAVINGS_GOAL_EXISTS');
      const record = {
        id: ref.id,
        userId,
        name: data.name,
        description: data.description || '',
        targetAmount,
        currentAmount: 0,
        deadline: admin.firestore.Timestamp.fromDate(deadline),
        icon: data.icon || '🎯',
        color: data.color || '#FF6B6B',
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
        sourceAccountIds: Array.isArray(data.sourceAccountIds) ? data.sourceAccountIds : [],
        targetAccountId: data.targetAccountId || null,
        contributionLedger: {},
      };
      transaction.create(ref, record);
      const result = serializeGoal(record);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async updateGoal(userId, goalId, data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const { targetAmount, deadline } = validateGoalInput(data);
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'savings_goal.update',
        payload: { id: goalId, name: data.name, description: data.description || '', targetAmount, deadline: deadline.toISOString(), sourceAccountIds: data.sourceAccountIds || [], targetAccountId: data.targetAccountId || null },
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }
      const ref = goalCollection(db, userId).doc(goalId);
      const snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw new AppError('Objectif introuvable', 404, 'SAVINGS_GOAL_NOT_FOUND');
      const previous = snapshot.data();
      const record = {
        ...previous,
        id: goalId,
        userId,
        name: data.name,
        description: data.description || '',
        targetAmount,
        currentAmount: Number(previous.currentAmount || 0),
        deadline: admin.firestore.Timestamp.fromDate(deadline),
        icon: data.icon || previous.icon || '🎯',
        color: data.color || previous.color || '#FF6B6B',
        isCompleted: Number(previous.currentAmount || 0) >= targetAmount,
        sourceAccountIds: Array.isArray(data.sourceAccountIds) ? data.sourceAccountIds : (previous.sourceAccountIds || []),
        targetAccountId: data.targetAccountId ?? previous.targetAccountId ?? null,
        updatedAt: now,
      };
      transaction.update(ref, record);
      const result = serializeGoal(record);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async deleteGoal(userId, goalId, idempotencyKeyValue) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(idempotencyKeyValue);
    let outcome;
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'savings_goal.delete',
        payload: { id: goalId },
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }
      const ref = goalCollection(db, userId).doc(goalId);
      const snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw new AppError('Objectif introuvable', 404, 'SAVINGS_GOAL_NOT_FOUND');
      if (Number(snapshot.data().currentAmount || 0) !== 0) {
        throw new AppError('Supprimez les contributions avant de supprimer cet objectif', 409, 'SAVINGS_GOAL_NOT_EMPTY');
      }
      const result = { id: goalId, deleted: true };
      transaction.delete(ref);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async createContribution(userId, goalId, data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const amount = Number(data.amount);
    const sourceType = sourceIsMobileMoney(data.sourceType) ? 'mobileMoney' : 'bank';
    const contributionId = String(data.contributionId || '');
    if (!contributionId || !data.sourceAccountId || !Number.isFinite(amount) || amount <= 0) {
      throw new AppError('Données contribution invalides', 400, 'INVALID_SAVINGS_CONTRIBUTION');
    }
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const goalRef = goalCollection(db, userId).doc(goalId);
    const sourceRef = accountRef(db, userId, sourceType, data.sourceAccountId);
    const ledger = ledgerRef(db, userId, sourceType, contributionId);
    const contributionDate = timestamp(data.contributionDate, now);
    const expectedMetadata = metadata({ userId, goalId, sourceAccountId: data.sourceAccountId, sourceType, amount });
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'savings.contribution.create',
        payload: { goalId, sourceAccountId: data.sourceAccountId, sourceType, amount, contributionId, contributionDate: contributionDate.toDate().toISOString() },
        needsTransactionQuota: true,
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }

      const [goalSnapshot, sourceSnapshot, ledgerSnapshot] = await Promise.all([
        transaction.get(goalRef),
        transaction.get(sourceRef),
        transaction.get(ledger),
      ]);
      if (!goalSnapshot.exists) throw new AppError('Objectif introuvable', 404, 'SAVINGS_GOAL_NOT_FOUND');
      if (!sourceSnapshot.exists || sourceSnapshot.data().userId !== userId) throw new AppError('Compte source introuvable ou non autorisé', 403, 'ACCOUNT_FORBIDDEN');
      const goal = goalSnapshot.data();
      const allowedSourceAccounts = Array.isArray(goal.sourceAccountIds) ? goal.sourceAccountIds : [];
      if (allowedSourceAccounts.length > 0 && !allowedSourceAccounts.includes(data.sourceAccountId)) {
        throw new AppError('Le compte source n’est pas autorisé pour cet objectif', 403, 'SAVINGS_SOURCE_ACCOUNT_FORBIDDEN');
      }
      const contributionLedger = goal.contributionLedger || {};
      const existingMetadata = contributionLedger[contributionId];
      if (ledgerSnapshot.exists) {
        const ledgerData = ledgerSnapshot.data();
        if (!metadataMatches(existingMetadata, expectedMetadata) && !metadataMatches({
          userId: ledgerData.userId,
          goalId: ledgerData.savingsGoalId,
          sourceAccountId: ledgerData.accountId || ledgerData.mobileMoneyAccountId,
          sourceType: ledgerData.sourceAccountType || 'bank',
          amount: ledgerData.amount,
        }, expectedMetadata)) {
          throw new AppError('Conflit avec une contribution existante', 409, 'SAVINGS_CONTRIBUTION_CONFLICT');
        }
        const result = serializeGoal({ ...goal, id: goalId });
        quotaService.recordOperation(transaction, context, result, now);
        outcome = { replayed: false, value: result };
        return;
      }
      if (existingMetadata && !metadataMatches(existingMetadata, expectedMetadata)) {
        throw new AppError('Conflit avec une contribution existante', 409, 'SAVINGS_CONTRIBUTION_CONFLICT');
      }
      const currentBalance = Number(sourceSnapshot.data().currentBalance || 0);
      if (currentBalance < amount) throw new AppError('Solde insuffisant pour cette contribution', 400, 'INSUFFICIENT_BALANCE');
      quotaService.assertTransactionQuota(context);

      const nextLedger = { ...contributionLedger, [contributionId]: expectedMetadata };
      const nextAmount = Number(goal.currentAmount || 0) + amount;
      transaction.update(goalRef, {
        currentAmount: nextAmount,
        isCompleted: nextAmount >= Number(goal.targetAmount || 0),
        updatedAt: now,
        contributionLedger: nextLedger,
      });
      transaction.update(sourceRef, { currentBalance: currentBalance - amount, updatedAt: now });
      if (sourceType === 'mobileMoney') {
        transaction.create(ledger, {
          id: ledger.id,
          userId,
          mobileMoneyAccountId: data.sourceAccountId,
          accountId: data.sourceAccountId,
          provider: sourceSnapshot.data().provider,
          externalId: `SAVINGS_${contributionId}`,
          type: 'payment',
          status: 'completed',
          amount,
          currency: sourceSnapshot.data().currency || 'XOF',
          description: `Contribution à l'objectif "${goal.name}"`,
          transactionDate: contributionDate,
          imported: false,
          createdAt: now,
          savingsGoalId: goalId,
          savingsContributionId: contributionId,
          sourceAccountType: 'mobileMoney',
        });
      } else {
        transaction.create(ledger, {
          id: ledger.id,
          userId,
          accountId: data.sourceAccountId,
          toAccountId: null,
          title: `Contribution épargne: ${goal.name}`,
          description: `Contribution à l'objectif "${goal.name}"`,
          amount,
          type: 'expense',
          category: 'Épargne',
          source: 'savings_goal',
          accountType: 'bank',
          savingsGoalId: goalId,
          savingsContributionId: contributionId,
          date: contributionDate,
          createdAt: now,
          updatedAt: now,
        });
      }
      incrementTransactionQuota(transaction, context, now);
      const result = serializeGoal({ ...goal, id: goalId, currentAmount: nextAmount, isCompleted: nextAmount >= Number(goal.targetAmount || 0), updatedAt: now, contributionLedger: nextLedger });
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async updateContribution(userId, contributionId, data) {
    return this._mutateContribution(userId, contributionId, data, false);
  }

  async deleteContribution(userId, contributionId, data) {
    return this._mutateContribution(userId, contributionId, data, true);
  }

  async _mutateContribution(userId, contributionId, data, remove) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const sourceType = sourceIsMobileMoney(data.sourceType) ? 'mobileMoney' : 'bank';
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const ledger = ledgerRef(db, userId, sourceType, contributionId);
    let outcome;
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: remove ? 'savings.contribution.delete' : 'savings.contribution.update',
        payload: { contributionId, sourceType, newAmount: remove ? null : Number(data.newAmount) },
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }
      const ledgerSnapshot = await transaction.get(ledger);
      if (!ledgerSnapshot.exists) throw new AppError('Contribution introuvable', 404, 'SAVINGS_CONTRIBUTION_NOT_FOUND');
      const ledgerData = ledgerSnapshot.data();
      if (ledgerData.userId !== userId) throw new AppError('Contribution non autorisée', 403, 'FORBIDDEN');
      const goalId = ledgerData.savingsGoalId;
      const accountId = ledgerData.accountId || ledgerData.mobileMoneyAccountId;
      const oldAmount = Number(ledgerData.amount);
      const newAmount = remove ? 0 : Number(data.newAmount);
      if (!goalId || !accountId || !Number.isFinite(oldAmount) || oldAmount <= 0 || (!remove && (!Number.isFinite(newAmount) || newAmount <= 0))) {
        throw new AppError('Contribution sans rattachement comptable valide', 400, 'INVALID_SAVINGS_CONTRIBUTION');
      }
      const goalRef = goalCollection(db, userId).doc(goalId);
      const sourceRef = accountRef(db, userId, sourceType, accountId);
      const [goalSnapshot, sourceSnapshot] = await Promise.all([
        transaction.get(goalRef),
        transaction.get(sourceRef),
      ]);
      if (!goalSnapshot.exists || !sourceSnapshot.exists) throw new AppError('Rattachement de contribution introuvable', 404, 'SAVINGS_CONTRIBUTION_NOT_FOUND');
      const goal = goalSnapshot.data();
      const currentBalance = Number(sourceSnapshot.data().currentBalance || 0);
      const nextBalance = currentBalance + oldAmount - newAmount;
      const nextGoalAmount = Number(goal.currentAmount || 0) - oldAmount + newAmount;
      if (nextBalance < 0) throw new AppError('Solde insuffisant pour cette modification', 400, 'INSUFFICIENT_BALANCE');
      if (nextGoalAmount < 0) throw new AppError('Montant objectif incohérent', 409, 'INVALID_SAVINGS_GOAL');
      const nextLedger = { ...(goal.contributionLedger || {}) };
      if (remove) delete nextLedger[contributionId];
      else nextLedger[contributionId] = metadata({ userId, goalId, sourceAccountId: accountId, sourceType, amount: newAmount });
      transaction.update(goalRef, {
        currentAmount: nextGoalAmount,
        isCompleted: nextGoalAmount >= Number(goal.targetAmount || 0),
        updatedAt: now,
        contributionLedger: nextLedger,
      });
      transaction.update(sourceRef, { currentBalance: nextBalance, updatedAt: now });
      if (remove) transaction.delete(ledger);
      else transaction.update(ledger, { amount: newAmount, updatedAt: now });
      const result = serializeGoal({ ...goal, id: goalId, currentAmount: nextGoalAmount, isCompleted: nextGoalAmount >= Number(goal.targetAmount || 0), updatedAt: now, contributionLedger: nextLedger });
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }
}

module.exports = new SavingsGoalService();
