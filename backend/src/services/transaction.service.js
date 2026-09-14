const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const fcmService = require('./fcm.service');

function toDate(val) {
  if (!val) return null;
  if (val instanceof Date) return val;
  if (typeof val === 'string') {
    const d = new Date(val);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (val.toDate && typeof val.toDate === 'function') {
    const d = val.toDate();
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (typeof val === 'object' && typeof val._seconds === 'number') {
    const d = new Date(val._seconds * 1000);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  return null;
}

function normalizeTransaction(doc) {
  const data = doc.data();
  return {
    id: doc.id,
    userId: data.userId,
    accountType: data.accountType || 'bank',
    accountId: data.accountId || null,
    toAccountId: data.toAccountId || null,
    title: data.title || data.description || 'Transaction',
    description: data.description || '',
    amount: Number(data.amount) || 0,
    type: data.type || 'expense',
    category: data.category || 'Autre',
    source: data.source || 'manual',
    date: data.date || data.createdAt || null,
    createdAt: data.createdAt || null,
    ...data,
  };
}

class TransactionService {
  async getAllTransactions({ page = 1, limit = 20, userId, type, category, startDate, endDate, sortBy = 'date', order = 'desc' }) {
    const db = getDb();
    let allTransactions;

    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));

    // `transactions` is the canonical collection written by the Flutter app and
    // the API. Legacy mobile-money imports are intentionally not mixed into the
    // operational ledger while that provider integration remains disabled.
    let query = db.collection('transactions');
    if (userId) query = query.where('userId', '==', userId);
    // The admin API paginates after filtering. A fixed Firestore limit here
    // silently omitted historical ledger entries and made global analytics
    // incorrect once the instance grew beyond 5,000 transactions.
    const snapshot = await query.get();
    allTransactions = snapshot.docs.map(normalizeTransaction);

    // Sort in-memory (date fields can be Timestamp/string)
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

    // Filters
    if (type) allTransactions = allTransactions.filter(t => t.type === type);
    if (category) allTransactions = allTransactions.filter(t => t.category === category);
    if (startDate) allTransactions = allTransactions.filter(t => {
      const d = toDate(t.date);
      return d && d >= new Date(startDate);
    });
    if (endDate) allTransactions = allTransactions.filter(t => {
      const d = toDate(t.date);
      return d && d <= new Date(endDate);
    });

    const total = allTransactions.length;
    const offset = (page - 1) * limit;
    const paginated = allTransactions.slice(offset, offset + limit);

    return {
      transactions: paginated,
      pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }

  async getTransactionById(userId, transactionId) {
    const db = getDb();
    const doc = await db.collection('transactions').doc(transactionId).get();

    if (!doc.exists || doc.data().userId !== userId) {
      throw new AppError('Transaction introuvable', 404, 'TRANSACTION_NOT_FOUND');
    }
    return normalizeTransaction(doc);
  }

  async getTransactionStats({ startDate, endDate }) {
    const db = getDb();
    
    let totalIncome = 0, totalExpense = 0, totalTransfers = 0, count = 0;
    const categoryBreakdown = {};
    const dailyVolume = {};
    // Analytics must use the whole canonical ledger; the client never reads
    // this collection directly.
    const snapshot = await db.collection('transactions').get();
    for (const txDoc of snapshot.docs) {
      const tx = normalizeTransaction(txDoc);
      const txDate = toDate(tx.date);
      if (!txDate || (startDate && txDate < new Date(startDate)) || (endDate && txDate > new Date(endDate))) continue;

      count++;
      if (tx.type === 'income') totalIncome += tx.amount;
      else if (tx.type === 'expense') totalExpense += tx.amount;
      else if (tx.type === 'transfer') totalTransfers += tx.amount;

      categoryBreakdown[tx.category] = (categoryBreakdown[tx.category] || 0) + tx.amount;
      const dayKey = txDate.toISOString().split('T')[0];
      dailyVolume[dayKey] ??= { income: 0, expense: 0, count: 0 };
      dailyVolume[dayKey].count++;
      if (tx.type === 'income') dailyVolume[dayKey].income += tx.amount;
      else if (tx.type === 'expense') dailyVolume[dayKey].expense += tx.amount;
    }

    return {
      totalTransactions: count,
      totalIncome,
      totalExpense,
      totalTransfers,
      netFlow: totalIncome - totalExpense,
      categoryBreakdown,
      dailyVolume,
    };
  }

  async createTransaction(data) {
    const db = getDb();
    const { userId, accountId, toAccountId, title, description, amount, type, category, source, date } = data;

    const normalizedAmount = Number(amount);
    if (!userId || !title || !Number.isFinite(normalizedAmount) || normalizedAmount <= 0 || !['income', 'expense', 'transfer'].includes(type)) {
      throw new AppError('Données manquantes: userId, title, amount, type sont requis', 400, 'MISSING_DATA');
    }
    if (!accountId) throw new AppError('accountId est requis', 400, 'MISSING_ACCOUNT');
    if (type === 'transfer' && (!toAccountId || toAccountId === accountId)) {
      throw new AppError('Un compte de destination différent est requis', 400, 'INVALID_TRANSFER');
    }

    const transactionRef = db.collection('transactions').doc();
    
    const now = admin.firestore.Timestamp.now();
    const transactionDate = date ? admin.firestore.Timestamp.fromDate(new Date(date)) : now;
    
    // Structure unifiée compatible avec Flutter
    const transactionData = {
      id: transactionRef.id,
      userId,
      accountId: accountId || null, // Compatibilité Flutter
      toAccountId: toAccountId || null, // Pour les transferts
      title,
      description: description || '',
      amount: normalizedAmount,
      type, // income, expense, transfer
      category: category || 'Autre',
      source: source || 'manual',
      date: transactionDate,
      createdAt: now,
      updatedAt: now,
    };

    await db.runTransaction(async (firestoreTransaction) => {
      // Flutter stores canonical bank accounts below the user document. Each
      // affected balance is read and updated in this same transaction as the
      // immutable transaction record.
      const deltas = { [accountId]: type === 'income' ? normalizedAmount : -normalizedAmount };
      if (type === 'transfer') deltas[toAccountId] = normalizedAmount;
      const accountRefs = Object.keys(deltas).map((id) =>
        db.collection('users').doc(userId).collection('accounts').doc(id)
      );
      const accountDocs = await Promise.all(accountRefs.map((ref) => firestoreTransaction.get(ref)));
      for (let index = 0; index < accountDocs.length; index += 1) {
        const accountDoc = accountDocs[index];
        const accountRef = accountRefs[index];
        if (!accountDoc.exists) throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');
        const accountData = accountDoc.data();
        if (accountData.userId && accountData.userId !== userId) {
          throw new AppError('Compte non autorisé', 403, 'ACCOUNT_FORBIDDEN');
        }
        const newBalance = Number(accountData.currentBalance ?? 0) + deltas[accountRef.id];
        if (newBalance < 0) {
          throw new AppError('Solde insuffisant pour cette transaction', 400, 'INSUFFICIENT_BALANCE');
        }
        firestoreTransaction.update(accountRef, { currentBalance: newBalance, updatedAt: now });
      }
      firestoreTransaction.set(transactionRef, transactionData);
    });

    // Envoyer une notification push après validation de la transaction
    try {
      const transactionWithId = { ...transactionData, id: transactionRef.id };
      await fcmService.sendTransactionNotification(userId, transactionWithId);
      console.log(`✅ Notification push envoyée pour la transaction ${transactionRef.id}`);
    } catch (error) {
      console.error(`⚠️ Erreur lors de l'envoi de la notification push:`, error.message);
      // Ne pas bloquer la transaction si la notification échoue
    }
    
    return { 
      id: transactionRef.id, 
      ...transactionData,
      date: transactionDate.toDate().toISOString(),
      createdAt: now.toDate().toISOString(),
      updatedAt: now.toDate().toISOString(),
    };
  }
}

module.exports = new TransactionService();
