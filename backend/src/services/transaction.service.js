const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const fcmService = require('./fcm.service');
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

function timestampFromInput(value, fallback) {
  if (!value) return fallback;
  const date = toDate(value);
  if (!date) throw new AppError('Date de transaction invalide', 400, 'INVALID_DATE');
  return admin.firestore.Timestamp.fromDate(date);
}

function iso(value) {
  return toDate(value)?.toISOString() || null;
}

function normalizeTransaction(doc) {
  const data = doc.data();
  return {
    id: doc.id,
    userId: data.userId,
    accountType: data.accountType || 'bank',
    accountId: data.accountId || data.mobileMoneyAccountId || null,
    toAccountId: data.toAccountId || null,
    title: data.title || data.description || 'Transaction',
    description: data.description || '',
    amount: Number(data.amount) || 0,
    type: data.type || 'expense',
    category: data.category || 'Autre',
    source: data.source || 'manual',
    date: data.date || data.transactionDate || data.createdAt || null,
    createdAt: data.createdAt || null,
    ...data,
  };
}

function serializeBankTransaction(data) {
  return { ...data, date: iso(data.date), createdAt: iso(data.createdAt), updatedAt: iso(data.updatedAt) };
}

function serializeMobileTransaction(data) {
  return { ...data, transactionDate: iso(data.transactionDate), createdAt: iso(data.createdAt) };
}

function assertCommonTransactionInput({ userId, title, description, amount, type }) {
  const normalizedAmount = Number(amount);
  if (!userId || (!title && !description) || !Number.isFinite(normalizedAmount) || normalizedAmount <= 0) {
    throw new AppError('Données transaction invalides', 400, 'MISSING_DATA');
  }
  if (!['income', 'expense', 'transfer'].includes(type)) {
    throw new AppError('Type de transaction invalide', 400, 'INVALID_TRANSACTION_TYPE');
  }
  return normalizedAmount;
}

function bankDeltas({ accountId, toAccountId, amount, type }) {
  const deltas = { [accountId]: type === 'income' ? amount : -amount };
  if (type === 'transfer') deltas[toAccountId] = amount;
  return deltas;
}

function deltaDifference(previousDeltas, nextDeltas) {
  const combined = {};
  Object.entries(previousDeltas).forEach(([id, delta]) => {
    combined[id] = (combined[id] || 0) - delta;
  });
  Object.entries(nextDeltas).forEach(([id, delta]) => {
    combined[id] = (combined[id] || 0) + delta;
  });
  return combined;
}

function mobileMoneyDelta(type, amount) {
  return ['deposit', 'refund'].includes(type) ? amount : -amount;
}

async function applyAccountDeltas(transaction, refs, deltas, userId, now) {
  const accountDocs = await Promise.all(refs.map((ref) => transaction.get(ref)));
  for (let index = 0; index < refs.length; index += 1) {
    const accountDoc = accountDocs[index];
    const accountRef = refs[index];
    if (!accountDoc.exists) throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');
    const accountData = accountDoc.data();
    if (accountData.userId && accountData.userId !== userId) throw new AppError('Compte non autorisé', 403, 'ACCOUNT_FORBIDDEN');
    const newBalance = Number(accountData.currentBalance ?? 0) + deltas[accountRef.id];
    if (newBalance < 0) throw new AppError('Solde insuffisant pour cette transaction', 400, 'INSUFFICIENT_BALANCE');
    transaction.update(accountRef, { currentBalance: newBalance, updatedAt: now });
  }
}

function incrementTransactionQuota(transaction, context, now) {
  if (!context.entitlement.isPremium) {
    transaction.set(context.transactionQuotaRef, {
      transactionCreates: admin.firestore.FieldValue.increment(1),
      updatedAt: now,
    }, { merge: true });
  }
}

class TransactionService {
  async getAllTransactions({ page = 1, limit = 20, userId, type, category, startDate, endDate, sortBy = 'date', order = 'desc' }) {
    const db = getDb();
    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
    let query = db.collection('transactions');
    if (userId) query = query.where('userId', '==', userId);
    const snapshot = await query.get();
    let allTransactions = snapshot.docs.map(normalizeTransaction);
    const dir = String(order).toLowerCase() === 'asc' ? 1 : -1;
    allTransactions.sort((a, b) => {
      const av = sortBy === 'date' || sortBy === 'createdAt' ? toDate(a[sortBy]) : a[sortBy];
      const bv = sortBy === 'date' || sortBy === 'createdAt' ? toDate(b[sortBy]) : b[sortBy];
      if (av == null && bv == null) return 0;
      if (av == null) return 1;
      if (bv == null) return -1;
      if (av instanceof Date && bv instanceof Date) return (av - bv) * dir;
      if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
      return String(av).localeCompare(String(bv)) * dir;
    });
    if (type) allTransactions = allTransactions.filter((transaction) => transaction.type === type);
    if (category) allTransactions = allTransactions.filter((transaction) => transaction.category === category);
    if (startDate) allTransactions = allTransactions.filter((transaction) => toDate(transaction.date) >= new Date(startDate));
    if (endDate) allTransactions = allTransactions.filter((transaction) => toDate(transaction.date) <= new Date(endDate));
    const total = allTransactions.length;
    const offset = (page - 1) * limit;
    return { transactions: allTransactions.slice(offset, offset + limit), pagination: { page, limit, total, totalPages: Math.ceil(total / limit) } };
  }

  async getTransactionById(userId, transactionId) {
    const doc = await getDb().collection('transactions').doc(transactionId).get();
    if (!doc.exists || doc.data().userId !== userId) throw new AppError('Transaction introuvable', 404, 'TRANSACTION_NOT_FOUND');
    return normalizeTransaction(doc);
  }

  async getTransactionStats({ startDate, endDate }) {
    let totalIncome = 0;
    let totalExpense = 0;
    let totalTransfers = 0;
    let count = 0;
    const categoryBreakdown = {};
    const dailyVolume = {};
    const snapshot = await getDb().collection('transactions').get();
    for (const transactionDoc of snapshot.docs) {
      const transaction = normalizeTransaction(transactionDoc);
      const transactionDate = toDate(transaction.date);
      if (!transactionDate || (startDate && transactionDate < new Date(startDate)) || (endDate && transactionDate > new Date(endDate))) continue;
      count += 1;
      if (transaction.type === 'income') totalIncome += transaction.amount;
      else if (transaction.type === 'expense') totalExpense += transaction.amount;
      else if (transaction.type === 'transfer') totalTransfers += transaction.amount;
      categoryBreakdown[transaction.category] = (categoryBreakdown[transaction.category] || 0) + transaction.amount;
      const dayKey = transactionDate.toISOString().split('T')[0];
      dailyVolume[dayKey] ??= { income: 0, expense: 0, count: 0 };
      dailyVolume[dayKey].count += 1;
      if (transaction.type === 'income') dailyVolume[dayKey].income += transaction.amount;
      if (transaction.type === 'expense') dailyVolume[dayKey].expense += transaction.amount;
    }
    return { totalTransactions: count, totalIncome, totalExpense, totalTransfers, netFlow: totalIncome - totalExpense, categoryBreakdown, dailyVolume };
  }

  async createTransaction(data) {
    const db = getDb();
    const accountType = data.accountType || 'bank';
    const now = admin.firestore.Timestamp.now();
    const amount = Number(data.amount);
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    let outcome;

    if (accountType === 'mobileMoney') {
      if (!data.mobileMoneyAccountId || !['deposit', 'withdrawal', 'transfer', 'payment', 'refund', 'fee'].includes(data.type)) throw new AppError('Données Mobile Money invalides', 400, 'MISSING_DATA');
      if (!Number.isFinite(amount) || amount <= 0) throw new AppError('Montant invalide', 400, 'INVALID_AMOUNT');
      const payload = { id: data.id || null, accountType, mobileMoneyAccountId: data.mobileMoneyAccountId, provider: data.provider, externalId: data.externalId, type: data.type, status: data.status || 'completed', amount, currency: data.currency || 'XOF', description: data.description || '', counterparty: data.counterparty || null, transactionDate: data.transactionDate || null };
      await db.runTransaction(async (transaction) => {
        const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'transaction.create', payload, needsTransactionQuota: true, now: now.toDate() });
        if (context.replay) { outcome = { replayed: true, value: context.result }; return; }
        quotaService.assertTransactionQuota(context);
        const base = db.collection('users').doc(data.userId);
        const accountRef = base.collection('mobileMoneyAccounts').doc(data.mobileMoneyAccountId);
        const accountDoc = await transaction.get(accountRef);
        if (!accountDoc.exists) throw new AppError('Compte Mobile Money introuvable', 404, 'ACCOUNT_NOT_FOUND');
        await applyAccountDeltas(transaction, [accountRef], { [accountRef.id]: mobileMoneyDelta(data.type, amount) }, data.userId, now);
        const mobileTransactions = base.collection('mobileMoneyTransactions');
        const transactionRef = data.id ? mobileTransactions.doc(data.id) : mobileTransactions.doc();
        const record = { id: transactionRef.id, userId: data.userId, mobileMoneyAccountId: data.mobileMoneyAccountId, provider: data.provider, externalId: data.externalId || transactionRef.id, type: data.type, status: data.status || 'completed', amount, currency: data.currency || 'XOF', description: data.description || '', counterparty: data.counterparty || null, transactionDate: timestampFromInput(data.transactionDate, now), imported: Boolean(data.imported), importedTransactionId: data.importedTransactionId || null, rawData: data.rawData || null, createdAt: now };
        const result = serializeMobileTransaction(record);
        transaction.create(transactionRef, record);
        incrementTransactionQuota(transaction, context, now);
        quotaService.recordOperation(transaction, context, result, now);
        outcome = { replayed: false, value: result };
      });
      return outcome.value;
    }

    const normalizedAmount = assertCommonTransactionInput({ userId: data.userId, title: data.title, description: data.description, amount, type: data.type });
    if (!data.accountId) throw new AppError('accountId est requis', 400, 'MISSING_ACCOUNT');
    if (data.type === 'transfer' && (!data.toAccountId || data.toAccountId === data.accountId)) throw new AppError('Un compte de destination différent est requis', 400, 'INVALID_TRANSFER');
    const payload = { id: data.id || null, accountType: 'bank', accountId: data.accountId, toAccountId: data.toAccountId || null, title: data.title || '', description: data.description || '', amount: normalizedAmount, type: data.type, category: data.category || 'Autre', source: data.source || 'manual', date: data.date || null };
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'transaction.create', payload, needsTransactionQuota: true, now: now.toDate() });
      if (context.replay) { outcome = { replayed: true, value: context.result }; return; }
      quotaService.assertTransactionQuota(context);
      const bankTransactions = db.collection('transactions');
      const transactionRef = data.id ? bankTransactions.doc(data.id) : bankTransactions.doc();
      const transactionDate = timestampFromInput(data.date, now);
      const transactionData = { id: transactionRef.id, userId: data.userId, accountType: 'bank', accountId: data.accountId, toAccountId: data.toAccountId || null, title: data.title || data.description || 'Transaction', description: data.description || '', amount: normalizedAmount, type: data.type, category: data.category || 'Autre', source: data.source || 'manual', date: transactionDate, createdAt: now, updatedAt: now };
      const deltas = bankDeltas({ accountId: data.accountId, toAccountId: data.toAccountId, amount: normalizedAmount, type: data.type });
      const refs = Object.keys(deltas).map((id) => db.collection('users').doc(data.userId).collection('accounts').doc(id));
      await applyAccountDeltas(transaction, refs, deltas, data.userId, now);
      const result = serializeBankTransaction(transactionData);
      transaction.create(transactionRef, transactionData);
      incrementTransactionQuota(transaction, context, now);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    if (!outcome.replayed) {
      try { await fcmService.sendTransactionNotification(data.userId, outcome.value); } catch (_) { /* notification failure never rolls back finance */ }
    }
    return outcome.value;
  }

  async updateTransaction(data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const accountType = data.accountType || 'bank';
    const payload = { ...data, userId: undefined, idempotencyKey: undefined };
    let outcome;
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'transaction.update', payload, now: now.toDate() });
      if (context.replay) { outcome = { replayed: true, value: context.result }; return; }
      const base = db.collection('users').doc(data.userId);
      const ref = accountType === 'mobileMoney' ? base.collection('mobileMoneyTransactions').doc(data.transactionId) : db.collection('transactions').doc(data.transactionId);
      const existing = await transaction.get(ref);
      if (!existing.exists || existing.data().userId !== data.userId) throw new AppError('Transaction introuvable', 404, 'TRANSACTION_NOT_FOUND');
      const previous = existing.data();
      if (accountType === 'mobileMoney') {
        const amount = Number(data.amount);
        if (!Number.isFinite(amount) || amount <= 0) throw new AppError('Montant invalide', 400, 'INVALID_AMOUNT');
        const accountId = data.mobileMoneyAccountId || previous.mobileMoneyAccountId;
        const accountRef = base.collection('mobileMoneyAccounts').doc(accountId);
        const delta = mobileMoneyDelta(data.type, amount) - mobileMoneyDelta(previous.type, Number(previous.amount));
        await applyAccountDeltas(transaction, [accountRef], { [accountRef.id]: delta }, data.userId, now);
        const updated = { ...previous, ...data, id: ref.id, userId: data.userId, mobileMoneyAccountId: accountId, amount, transactionDate: timestampFromInput(data.transactionDate, previous.transactionDate), updatedAt: now };
        delete updated.transactionId;
        delete updated.accountType;
        delete updated.idempotencyKey;
        const result = serializeMobileTransaction(updated);
        transaction.update(ref, updated);
        quotaService.recordOperation(transaction, context, result, now);
        outcome = { replayed: false, value: result };
        return;
      }
      const amount = assertCommonTransactionInput({ userId: data.userId, title: data.title, description: data.description, amount: data.amount, type: data.type });
      if (!data.accountId) throw new AppError('accountId est requis', 400, 'MISSING_ACCOUNT');
      if (data.type === 'transfer' && (!data.toAccountId || data.toAccountId === data.accountId)) throw new AppError('Un compte de destination différent est requis', 400, 'INVALID_TRANSFER');
      const previousDeltas = bankDeltas({ accountId: previous.accountId, toAccountId: previous.toAccountId, amount: Number(previous.amount), type: previous.type });
      const nextDeltas = bankDeltas({ accountId: data.accountId, toAccountId: data.toAccountId, amount, type: data.type });
      const combined = deltaDifference(previousDeltas, nextDeltas);
      const refs = Object.keys(combined).map((id) => base.collection('accounts').doc(id));
      await applyAccountDeltas(transaction, refs, combined, data.userId, now);
      const updated = { ...previous, ...data, id: ref.id, userId: data.userId, accountType: 'bank', amount, date: timestampFromInput(data.date, previous.date), createdAt: previous.createdAt, updatedAt: now };
      delete updated.transactionId;
      delete updated.idempotencyKey;
      const result = serializeBankTransaction(updated);
      transaction.update(ref, updated);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async deleteTransaction(data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const accountType = data.accountType || 'bank';
    let outcome;
    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, { db, userId: data.userId, idempotencyKey, operation: 'transaction.delete', payload: { accountType, transactionId: data.transactionId }, now: now.toDate() });
      if (context.replay) { outcome = { replayed: true, value: context.result }; return; }
      const base = db.collection('users').doc(data.userId);
      const ref = accountType === 'mobileMoney' ? base.collection('mobileMoneyTransactions').doc(data.transactionId) : db.collection('transactions').doc(data.transactionId);
      const existing = await transaction.get(ref);
      if (!existing.exists || existing.data().userId !== data.userId) throw new AppError('Transaction introuvable', 404, 'TRANSACTION_NOT_FOUND');
      const record = existing.data();
      if (accountType === 'mobileMoney') {
        const accountRef = base.collection('mobileMoneyAccounts').doc(record.mobileMoneyAccountId);
        await applyAccountDeltas(transaction, [accountRef], { [accountRef.id]: -mobileMoneyDelta(record.type, Number(record.amount)) }, data.userId, now);
      } else {
        const deltas = bankDeltas({ accountId: record.accountId, toAccountId: record.toAccountId, amount: Number(record.amount), type: record.type });
        const reversed = Object.fromEntries(Object.entries(deltas).map(([id, delta]) => [id, -delta]));
        const refs = Object.keys(reversed).map((id) => base.collection('accounts').doc(id));
        await applyAccountDeltas(transaction, refs, reversed, data.userId, now);
      }
      const result = { id: data.transactionId, deleted: true };
      transaction.delete(ref);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  /**
   * Backfill legacy bank transactions through the authenticated backend.
   * This is metadata repair only: it never changes an amount or a balance,
   * and the completion marker makes retries idempotent.
   */
  async migrateMissingAccountId({ userId, defaultAccountId }) {
    if (!userId || !defaultAccountId) {
      throw new AppError('Un compte par défaut est requis', 400, 'MISSING_ACCOUNT');
    }
    const db = getDb();
    const userRef = db.collection('users').doc(userId);
    const accountRef = userRef.collection('accounts').doc(defaultAccountId);
    const markerRef = userRef.collection('migrations').doc('transactionAccountId_v1');
    const account = await accountRef.get();
    if (!account.exists || account.data().userId !== userId) {
      throw new AppError('Compte par défaut introuvable ou non autorisé', 403, 'ACCOUNT_FORBIDDEN');
    }

    const marker = await markerRef.get();
    if (marker.exists && marker.data().done === true) return marker.data();

    const baseQuery = db.collection('transactions').where('userId', '==', userId);
    const [nullSnapshot, emptySnapshot] = await Promise.all([
      baseQuery.where('accountId', '==', null).get(),
      baseQuery.where('accountId', '==', '').get(),
    ]);
    const docsById = new Map();
    [...nullSnapshot.docs, ...emptySnapshot.docs].forEach((doc) => docsById.set(doc.id, doc));
    const missingTransactions = [...docsById.values()];

    const now = admin.firestore.Timestamp.now();
    let updatedCount = 0;
    for (let index = 0; index < missingTransactions.length; index += 450) {
      const batch = db.batch();
      missingTransactions.slice(index, index + 450).forEach((doc) => {
        batch.update(doc.ref, { accountId: defaultAccountId, updatedAt: now });
        updatedCount += 1;
      });
      batch.set(markerRef, {
        done: index + 450 >= missingTransactions.length,
        updatedCount,
        defaultAccountId,
        updatedAt: now,
      }, { merge: true });
      await batch.commit();
    }

    if (missingTransactions.length === 0) {
      await markerRef.set({
        done: true,
        updatedCount: 0,
        defaultAccountId,
        updatedAt: now,
      }, { merge: true });
    }
    return { done: true, updatedCount, defaultAccountId, updatedAt: now.toDate().toISOString() };
  }
}

const transactionService = new TransactionService();
transactionService.deltaDifference = deltaDifference;

module.exports = transactionService;
