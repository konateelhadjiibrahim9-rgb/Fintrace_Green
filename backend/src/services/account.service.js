const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');
const quotaService = require('./quota.service');

const ACCOUNT_SORT_FIELDS = new Set([
  'accountType',
  'createdAt',
  'currency',
  'isDefault',
  'type',
  'updatedAt',
]);
const ACCOUNT_DATE_SORT_FIELDS = new Set(['createdAt', 'updatedAt']);

function invalidPagination(parameterName) {
  return new AppError(
    `${parameterName} doit être un entier sûr supérieur ou égal à 1`,
    400,
    'INVALID_PAGINATION',
  );
}

function parsePaginationValue(value, defaultValue, parameterName) {
  if (value === undefined) return defaultValue;
  if (typeof value !== 'string' && typeof value !== 'number') {
    throw invalidPagination(parameterName);
  }

  const normalized = typeof value === 'string' ? value.trim() : value;
  const parsed = typeof normalized === 'number'
    ? normalized
    : (/^\d+$/.test(normalized) ? Number(normalized) : NaN);

  if (!Number.isSafeInteger(parsed) || parsed < 1) {
    throw invalidPagination(parameterName);
  }
  return parsed;
}

function normalizeAccountListOptions({ page, limit, sortBy, order }) {
  const safePage = parsePaginationValue(page, 1, 'page');
  const safeLimit = Math.min(100, parsePaginationValue(limit, 20, 'limit'));
  const safeSortBy = sortBy === undefined ? 'createdAt' : sortBy;
  const safeOrder = order === undefined ? 'desc' : order;

  if (typeof safeSortBy !== 'string' || !ACCOUNT_SORT_FIELDS.has(safeSortBy)) {
    throw new AppError('Champ de tri non autorisé pour les comptes', 400, 'INVALID_SORT_FIELD');
  }
  if (typeof safeOrder !== 'string' || !['asc', 'desc'].includes(safeOrder.trim().toLowerCase())) {
    throw new AppError('order doit valoir asc ou desc', 400, 'INVALID_SORT_ORDER');
  }

  return {
    page: safePage,
    limit: safeLimit,
    sortBy: safeSortBy,
    order: safeOrder.trim().toLowerCase(),
  };
}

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

function isMobileMoneyType(type) {
  return String(type || '').toUpperCase() === 'MOBILE_MONEY' ||
    String(type || '').toLowerCase() === 'mobilemoney';
}

function accountCollectionName(isMobileMoney) {
  return isMobileMoney ? 'mobileMoneyAccounts' : 'accounts';
}

function serializeUserAccount(data, isMobileMoney) {
  const record = { ...data };
  for (const key of ['createdAt', 'updatedAt', 'lastSyncDate']) {
    if (record[key]) record[key] = toDate(record[key])?.toISOString() || null;
  }
  return {
    ...record,
    accountType: isMobileMoney ? 'mobileMoney' : 'bank',
    type: isMobileMoney ? 'MOBILE_MONEY' : record.type,
    currentBalance: Number(record.currentBalance || 0),
  };
}

function incrementTransactionQuota(transaction, context, now) {
  if (!context.entitlement.isPremium) {
    transaction.set(context.transactionQuotaRef, {
      transactionCreates: admin.firestore.FieldValue.increment(1),
      updatedAt: now,
    }, { merge: true });
  }
}

class AccountService {
  async getAllAccounts({ page = 1, limit = 20, userId, type, sortBy = 'createdAt', order = 'desc' }) {
    ({ page, limit, sortBy, order } = normalizeAccountListOptions({ page, limit, sortBy, order }));
    const db = getDb();

    let query = db.collection('users');
    let allAccounts = [];

    if (userId) {
      // Récupérer les comptes d'un utilisateur spécifique
      const userRef = db.collection('users').doc(userId);
      
      // Comptes bancaires
      const bankSnapshot = await userRef.collection('accounts').get();
      const bankAccounts = bankSnapshot.docs.map(doc => ({
        id: doc.id,
        userId,
        accountType: 'bank',
        ...doc.data()
      }));
      
      // Comptes Mobile Money
      const mmSnapshot = await userRef.collection('mobileMoneyAccounts').get();
      const mmAccounts = mmSnapshot.docs.map(doc => {
        const data = doc.data();
        return {
          id: doc.id,
          userId,
          accountType: 'mobileMoney',
          // Mapper les champs vers le format unifié
          name: data.provider ? `Compte ${data.provider}` : 'Compte Mobile Money',
          type: 'MOBILE_MONEY',
          initialBalance: data.currentBalance ?? data.balance ?? 0,
          currentBalance: data.currentBalance ?? data.balance ?? 0,
          currency: data.currency || 'XOF',
          bankName: data.provider,
          accountNumber: data.phoneNumber,
          isDefault: data.isDefault || false,
          color: '#FF6B35',
          icon: '📱',
          provider: data.provider,
          phoneNumber: data.phoneNumber,
          ...data
        };
      });
      
      allAccounts = [...bankAccounts, ...mmAccounts];
    } else {
      // Récupérer tous les comptes (admin view)
      const usersSnapshot = await db.collection('users').get();
      for (const userDoc of usersSnapshot.docs) {
        // Comptes bancaires
        const bankSnapshot = await userDoc.ref.collection('accounts').get();
        bankSnapshot.docs.forEach(doc => {
          allAccounts.push({
            id: doc.id,
            userId: userDoc.id,
            accountType: 'bank',
            ...doc.data()
          });
        });
        
        // Comptes Mobile Money
        const mmSnapshot = await userDoc.ref.collection('mobileMoneyAccounts').get();
        mmSnapshot.docs.forEach(doc => {
          const data = doc.data();
          allAccounts.push({
            id: doc.id,
            userId: userDoc.id,
            accountType: 'mobileMoney',
            name: data.provider ? `Compte ${data.provider}` : 'Compte Mobile Money',
            type: 'MOBILE_MONEY',
            initialBalance: data.currentBalance ?? data.balance ?? 0,
            currentBalance: data.currentBalance ?? data.balance ?? 0,
            currency: data.currency || 'XOF',
            bankName: data.provider,
            accountNumber: data.phoneNumber,
            isDefault: data.isDefault || false,
            color: '#FF6B35',
            icon: '📱',
            provider: data.provider,
            phoneNumber: data.phoneNumber,
            ...data
          });
        });
      }
    }

    // Filtrer par type si demandé
    if (type) {
      allAccounts = allAccounts.filter(a => a.type === type);
    }

    // Tri
    const dir = String(order).toLowerCase() === 'asc' ? 1 : -1;
    allAccounts.sort((a, b) => {
      const av = ACCOUNT_DATE_SORT_FIELDS.has(sortBy) ? toDate(a[sortBy]) : a[sortBy];
      const bv = ACCOUNT_DATE_SORT_FIELDS.has(sortBy) ? toDate(b[sortBy]) : b[sortBy];
      if (av == null && bv == null) return 0;
      if (av == null) return 1;
      if (bv == null) return -1;
      if (av instanceof Date && bv instanceof Date) return (av - bv) * dir;
      if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
      return String(av).localeCompare(String(bv)) * dir;
    });

    const total = allAccounts.length;
    const offset = page > total ? total : (page - 1) * limit;
    const paginated = allAccounts.slice(offset, offset + limit);

    return {
      accounts: paginated,
      pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }

  async getAccountById(userId, accountId) {
    const db = getDb();
    const userRef = db.collection('users').doc(userId);

    // Essayer dans les comptes bancaires
    const bankDoc = await userRef.collection('accounts').doc(accountId).get();
    if (bankDoc.exists) {
      return { id: bankDoc.id, userId, accountType: 'bank', ...bankDoc.data() };
    }

    // Essayer dans les comptes Mobile Money
    const mmDoc = await userRef.collection('mobileMoneyAccounts').doc(accountId).get();
    if (mmDoc.exists) {
      const data = mmDoc.data();
      return {
        id: mmDoc.id,
        userId,
        accountType: 'mobileMoney',
        name: data.provider ? `Compte ${data.provider}` : 'Compte Mobile Money',
        type: 'MOBILE_MONEY',
        initialBalance: data.currentBalance ?? data.balance ?? 0,
        currentBalance: data.currentBalance ?? data.balance ?? 0,
        currency: data.currency || 'XOF',
        bankName: data.provider,
        accountNumber: data.phoneNumber,
        isDefault: data.isDefault || false,
        color: '#FF6B35',
        icon: '📱',
        provider: data.provider,
        phoneNumber: data.phoneNumber,
        ...data
      };
    }

    throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');
  }

  async createAccount(data) {
    const db = getDb();
    const { userId, name, type, initialBalance, currency, bankName, accountNumber, isDefault, color, icon, provider, phoneNumber } = data;

    if (!userId || !name || !type) {
      throw new AppError('Données manquantes: userId, name, type sont requis', 400, 'MISSING_DATA');
    }

    const now = admin.firestore.Timestamp.now();

    if (type === 'MOBILE_MONEY' && provider && phoneNumber) {
      // Créer un compte Mobile Money
      const accountRef = db.collection('users').doc(userId).collection('mobileMoneyAccounts').doc();
      
      const accountData = {
        id: accountRef.id,
        userId,
        provider,
        phoneNumber,
        balance: initialBalance || 0,
        currency: currency || 'XOF',
        isDefault: isDefault || false,
        createdAt: now,
        updatedAt: now,
      };

      await accountRef.set(accountData);
      logger.info(`Mobile Money account created: ${accountRef.id} for user ${userId}`);
      
      return {
        id: accountRef.id,
        ...accountData,
        name: `Compte ${provider}`,
        type: 'MOBILE_MONEY',
        initialBalance: accountData.balance,
        currentBalance: accountData.balance,
        bankName: provider,
        accountNumber: phoneNumber,
        color: '#FF6B35',
        icon: '📱',
      };
    } else {
      // Créer un compte bancaire
      const accountRef = db.collection('users').doc(userId).collection('accounts').doc();
      
      const accountData = {
        id: accountRef.id,
        userId,
        name,
        type,
        initialBalance: initialBalance || 0,
        currentBalance: initialBalance || 0,
        currency: currency || 'XOF',
        bankName,
        accountNumber,
        isDefault: isDefault || false,
        color: color || '#1F77F2',
        icon: icon || '💰',
        createdAt: now,
        updatedAt: now,
      };

      await accountRef.set(accountData);
      logger.info(`Bank account created: ${accountRef.id} for user ${userId}`);
      
      return { id: accountRef.id, ...accountData };
    }
  }

  async updateAccount(userId, accountId, updates) {
    const db = getDb();
    const userRef = db.collection('users').doc(userId);

    // Déterminer si c'est un compte bancaire ou Mobile Money
    const bankDoc = await userRef.collection('accounts').doc(accountId).get();
    let isMobileMoney = false;
    
    if (!bankDoc.exists) {
      const mmDoc = await userRef.collection('mobileMoneyAccounts').doc(accountId).get();
      if (!mmDoc.exists) {
        throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');
      }
      isMobileMoney = true;
    }

    const allowedFields = isMobileMoney 
      ? ['balance', 'currency', 'isDefault', 'provider', 'phoneNumber']
      : ['name', 'type', 'currentBalance', 'currency', 'bankName', 'accountNumber', 'isDefault', 'color', 'icon'];
    
    const sanitized = {};
    for (const key of allowedFields) {
      if (updates[key] !== undefined) {
        sanitized[key] = updates[key];
      }
    }
    sanitized.updatedAt = admin.firestore.Timestamp.now();

    const collectionName = isMobileMoney ? 'mobileMoneyAccounts' : 'accounts';
    await userRef.collection(collectionName).doc(accountId).update(sanitized);

    logger.info(`Account ${accountId} updated for user ${userId}`);
    return await this.getAccountById(userId, accountId);
  }

  async deleteAccount(userId, accountId) {
    const db = getDb();
    const userRef = db.collection('users').doc(userId);

    // Essayer de supprimer des comptes bancaires
    const bankDoc = await userRef.collection('accounts').doc(accountId).get();
    if (bankDoc.exists) {
      await userRef.collection('accounts').doc(accountId).delete();
      logger.info(`Bank account ${accountId} deleted for user ${userId}`);
      return { message: 'Compte supprimé avec succès' };
    }

    // Essayer de supprimer des comptes Mobile Money
    const mmDoc = await userRef.collection('mobileMoneyAccounts').doc(accountId).get();
    if (mmDoc.exists) {
      await userRef.collection('mobileMoneyAccounts').doc(accountId).delete();
      logger.info(`Mobile Money account ${accountId} deleted for user ${userId}`);
      return { message: 'Compte supprimé avec succès' };
    }

    throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');
  }

  /**
   * User-facing account creation. The account and its optional opening ledger
   * entry are committed in one Firestore transaction. A zero opening balance
   * deliberately creates no ledger entry and consumes no transaction quota.
   */
  async createUserAccount(userId, data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const isMobileMoney = isMobileMoneyType(data.type || data.accountType);
    const initialBalance = Number(data.initialBalance ?? data.currentBalance ?? 0);
    if (!userId || !Number.isFinite(initialBalance) || initialBalance < 0) {
      throw new AppError('Données de compte invalides', 400, 'INVALID_ACCOUNT');
    }
    if (isMobileMoney) {
      if (!data.provider || !data.phoneNumber) {
        throw new AppError('Provider et numéro Mobile Money requis', 400, 'INVALID_ACCOUNT');
      }
    } else if (!data.name || !data.type) {
      throw new AppError('Nom et type de compte requis', 400, 'INVALID_ACCOUNT');
    }

    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    const collection = db.collection('users').doc(userId).collection(
      accountCollectionName(isMobileMoney),
    );
    const accountRef = data.id ? collection.doc(String(data.id)) : collection.doc();
    const payload = {
      id: accountRef.id,
      accountType: isMobileMoney ? 'mobileMoney' : 'bank',
      name: data.name || data.accountName || '',
      type: data.type || 'MOBILE_MONEY',
      provider: data.provider || null,
      phoneNumber: data.phoneNumber || null,
      initialBalance,
      currency: data.currency || 'XOF',
      bankName: data.bankName || null,
      accountNumber: data.accountNumber || null,
      isDefault: Boolean(data.isDefault),
      color: data.color || (isMobileMoney ? '#FF6B35' : '#1F77F2'),
      icon: data.icon || (isMobileMoney ? '📱' : '💰'),
    };
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'account.create',
        payload,
        needsTransactionQuota: initialBalance > 0,
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }

      const existing = await transaction.get(accountRef);
      if (existing.exists) {
        throw new AppError('Un identifiant de compte existe déjà', 409, 'ACCOUNT_EXISTS');
      }
      if (initialBalance > 0) quotaService.assertTransactionQuota(context);

      const siblingSnapshot = payload.isDefault
        ? await transaction.get(collection.where('isDefault', '==', true))
        : null;
      if (siblingSnapshot) {
        for (const sibling of siblingSnapshot.docs) {
          transaction.update(sibling.ref, { isDefault: false, updatedAt: now });
        }
      }

      const record = isMobileMoney
        ? {
            id: accountRef.id,
            userId,
            provider: data.provider,
            phoneNumber: data.phoneNumber,
            accountName: data.accountName || data.name || `Compte ${data.provider}`,
            isActive: data.isActive ?? true,
            currentBalance: initialBalance,
            currency: data.currency || 'XOF',
            isDefault: Boolean(data.isDefault),
            color: data.color || '#FF6B35',
            icon: data.icon || '📱',
            createdAt: now,
            updatedAt: now,
          }
        : {
            id: accountRef.id,
            userId,
            name: data.name,
            type: data.type,
            initialBalance,
            currentBalance: initialBalance,
            currency: data.currency || 'XOF',
            bankName: data.bankName || null,
            accountNumber: data.accountNumber || null,
            isDefault: Boolean(data.isDefault),
            color: data.color || '#1F77F2',
            icon: data.icon || '💰',
            createdAt: now,
            updatedAt: now,
          };
      transaction.create(accountRef, record);

      if (initialBalance > 0) {
        const ledgerId = `account_init_${accountRef.id}`;
        if (isMobileMoney) {
          const ledgerRef = db.collection('users').doc(userId)
            .collection('mobileMoneyTransactions').doc(ledgerId);
          transaction.create(ledgerRef, {
            id: ledgerId,
            userId,
            mobileMoneyAccountId: accountRef.id,
            provider: data.provider,
            externalId: `INITIAL_${accountRef.id}`,
            type: 'deposit',
            status: 'completed',
            amount: initialBalance,
            currency: data.currency || 'XOF',
            description: 'Solde initial',
            counterparty: 'Création du compte',
            transactionDate: now,
            imported: false,
            createdAt: now,
          });
        } else {
          const ledgerRef = db.collection('transactions').doc(ledgerId);
          transaction.create(ledgerRef, {
            id: ledgerId,
            userId,
            accountId: accountRef.id,
            toAccountId: null,
            title: `Solde initial - ${data.name}`,
            description: `Solde initial du compte ${data.name}`,
            amount: initialBalance,
            type: 'income',
            category: 'Solde initial',
            source: 'Initialisation',
            currency: data.currency || 'XOF',
            date: now,
            createdAt: now,
            updatedAt: now,
          });
        }
        incrementTransactionQuota(transaction, context, now);
      }

      const result = serializeUserAccount(record, isMobileMoney);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async updateUserAccount(userId, accountId, data) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(data.idempotencyKey);
    for (const protectedField of ['currentBalance', 'initialBalance', 'balance']) {
      if (data[protectedField] !== undefined) {
        throw new AppError('Le solde est modifiable uniquement par une transaction', 400, 'ACCOUNT_BALANCE_SERVER_ONLY');
      }
    }
    const payload = { accountId, ...data, idempotencyKey: undefined };
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'account.update',
        payload,
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }

      const userRef = db.collection('users').doc(userId);
      const bankRef = userRef.collection('accounts').doc(accountId);
      const mmRef = userRef.collection('mobileMoneyAccounts').doc(accountId);
      const [bankDoc, mmDoc] = await Promise.all([
        transaction.get(bankRef),
        transaction.get(mmRef),
      ]);
      const isMobileMoney = !bankDoc.exists && mmDoc.exists;
      const ref = isMobileMoney ? mmRef : bankRef;
      const existing = isMobileMoney ? mmDoc : bankDoc;
      if (!existing.exists) throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');

      const allowedFields = isMobileMoney
        ? ['accountName', 'provider', 'phoneNumber', 'isActive', 'currency', 'isDefault', 'color', 'icon', 'lastSyncDate', 'lastSyncError']
        : ['name', 'type', 'currency', 'bankName', 'accountNumber', 'isDefault', 'color', 'icon'];
      const updates = {};
      for (const field of allowedFields) {
        if (data[field] !== undefined) {
          updates[field] = field === 'lastSyncDate'
            ? (data[field] ? admin.firestore.Timestamp.fromDate(new Date(data[field])) : null)
            : data[field];
        }
      }
      if (data.isDefault === true) {
        const siblings = await transaction.get(
          userRef.collection(accountCollectionName(isMobileMoney)).where('isDefault', '==', true),
        );
        for (const sibling of siblings.docs) {
          if (sibling.id !== accountId) transaction.update(sibling.ref, { isDefault: false, updatedAt: now });
        }
      }
      updates.updatedAt = now;
      transaction.update(ref, updates);
      const result = serializeUserAccount({ ...existing.data(), ...updates, id: accountId, userId }, isMobileMoney);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async deleteUserAccount(userId, accountId, idempotencyKeyValue) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const idempotencyKey = quotaService.requireIdempotencyKey(idempotencyKeyValue);
    let outcome;

    await db.runTransaction(async (transaction) => {
      const context = await quotaService.loadMutationContext(transaction, {
        db,
        userId,
        idempotencyKey,
        operation: 'account.delete',
        payload: { accountId },
        now: now.toDate(),
      });
      if (context.replay) {
        outcome = { replayed: true, value: context.result };
        return;
      }

      const userRef = db.collection('users').doc(userId);
      const bankRef = userRef.collection('accounts').doc(accountId);
      const mmRef = userRef.collection('mobileMoneyAccounts').doc(accountId);
      const [bankDoc, mmDoc] = await Promise.all([
        transaction.get(bankRef),
        transaction.get(mmRef),
      ]);
      const isMobileMoney = !bankDoc.exists && mmDoc.exists;
      const existing = isMobileMoney ? mmDoc : bankDoc;
      const ref = isMobileMoney ? mmRef : bankRef;
      if (!existing.exists) throw new AppError('Compte introuvable', 404, 'ACCOUNT_NOT_FOUND');

      const linked = isMobileMoney
        ? await transaction.get(userRef.collection('mobileMoneyTransactions').where('mobileMoneyAccountId', '==', accountId).limit(1))
        : await Promise.all([
            transaction.get(db.collection('transactions').where('userId', '==', userId).where('accountId', '==', accountId).limit(1)),
            transaction.get(db.collection('transactions').where('userId', '==', userId).where('toAccountId', '==', accountId).limit(1)),
          ]);
      const hasLinkedTransactions = Array.isArray(linked)
        ? linked.some((snapshot) => !snapshot.empty)
        : !linked.empty;
      if (hasLinkedTransactions) {
        throw new AppError('Supprimez ou réaffectez les transactions liées avant de supprimer ce compte', 409, 'ACCOUNT_HAS_TRANSACTIONS');
      }

      const result = { id: accountId, deleted: true };
      transaction.delete(ref);
      quotaService.recordOperation(transaction, context, result, now);
      outcome = { replayed: false, value: result };
    });
    return outcome.value;
  }

  async resetUserFinancialData(userId) {
    if (!userId) throw new AppError('Utilisateur requis', 400, 'MISSING_USER');
    const db = getDb();
    const userRef = db.collection('users').doc(userId);

    const deleteQuery = async (query) => {
      let deleted = 0;
      while (true) {
        const snapshot = await query.limit(450).get();
        if (snapshot.empty) break;
        const batch = db.batch();
        snapshot.docs.forEach((doc) => batch.delete(doc.ref));
        await batch.commit();
        deleted += snapshot.size;
        if (snapshot.size < 450) break;
      }
      return deleted;
    };

    const report = {
      success: true,
      accountsDeleted: await deleteQuery(userRef.collection('accounts')),
      mobileMoneyAccountsDeleted: await deleteQuery(userRef.collection('mobileMoneyAccounts')),
      transactionsDeleted: await deleteQuery(db.collection('transactions').where('userId', '==', userId)),
      mobileMoneyTransactionsDeleted: await deleteQuery(userRef.collection('mobileMoneyTransactions')),
      savingsGoalsDeleted: await deleteQuery(userRef.collection('savings_goals')),
      budgetsDeleted: await deleteQuery(userRef.collection('budgets')),
      legacyTransactionsDeleted: await deleteQuery(userRef.collection('transactions')),
      paymentHistoryDeleted: 0,
    };

    await userRef.set({
      preferences: {},
      lastResetAt: admin.firestore.Timestamp.now(),
    }, { merge: true });
    return report;
  }

  async getAccountStats(userId) {
    const db = getDb();
    const userRef = db.collection('users').doc(userId);

    let totalBalance = 0;
    let bankCount = 0;
    let mmCount = 0;
    const currencyBreakdown = {};

    // Comptes bancaires
    const bankSnapshot = await userRef.collection('accounts').get();
    bankSnapshot.docs.forEach(doc => {
      const data = doc.data();
      const balance = data.currentBalance || 0;
      const currency = data.currency || 'XOF';
      totalBalance += balance;
      bankCount++;
      currencyBreakdown[currency] = (currencyBreakdown[currency] || 0) + balance;
    });

    // Comptes Mobile Money
    const mmSnapshot = await userRef.collection('mobileMoneyAccounts').get();
    mmSnapshot.docs.forEach(doc => {
      const data = doc.data();
      const balance = data.currentBalance ?? data.balance ?? 0;
      const currency = data.currency || 'XOF';
      totalBalance += balance;
      mmCount++;
      currencyBreakdown[currency] = (currencyBreakdown[currency] || 0) + balance;
    });

    return {
      totalAccounts: bankCount + mmCount,
      bankAccounts: bankCount,
      mobileMoneyAccounts: mmCount,
      totalBalance,
      currencyBreakdown,
    };
  }
}

module.exports = new AccountService();
