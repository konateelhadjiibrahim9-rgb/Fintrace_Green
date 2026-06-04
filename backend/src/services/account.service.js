const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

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

class AccountService {
  async getAllAccounts({ page = 1, limit = 20, userId, type, sortBy = 'createdAt', order = 'desc' }) {
    const db = getDb();
    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));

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
          initialBalance: data.balance || 0,
          currentBalance: data.balance || 0,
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
            initialBalance: data.balance || 0,
            currentBalance: data.balance || 0,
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
      const av = sortBy === 'createdAt' || sortBy === 'updatedAt' ? toDate(a[sortBy]) : a[sortBy];
      const bv = sortBy === 'createdAt' || sortBy === 'updatedAt' ? toDate(b[sortBy]) : b[sortBy];
      if (av == null && bv == null) return 0;
      if (av == null) return 1;
      if (bv == null) return -1;
      if (av instanceof Date && bv instanceof Date) return (av - bv) * dir;
      if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
      return String(av).localeCompare(String(bv)) * dir;
    });

    const total = allAccounts.length;
    const offset = (page - 1) * limit;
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
        initialBalance: data.balance || 0,
        currentBalance: data.balance || 0,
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
      const balance = data.balance || 0;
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
