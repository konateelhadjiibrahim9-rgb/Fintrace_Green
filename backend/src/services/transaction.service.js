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

class TransactionService {
  async getAllTransactions({ page = 1, limit = 20, userId, type, category, startDate, endDate, sortBy = 'date', order = 'desc' }) {
    const db = getDb();
    let allTransactions = [];

    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));

    if (userId) {
      // Récupérer les transactions bancaires et Mobile Money en parallèle
      // Utilise la collection racine 'transactions' (structure unifiée)
      const [snapshot, mmSnapshot] = await Promise.all([
        db.collection('transactions').where('userId', '==', userId).get(),
        db.collection('users').doc(userId).collection('mobileMoneyTransactions').get(),
      ]);

      const bankTransactions = snapshot.docs.map(doc => {
        const data = doc.data();
        return { 
          id: doc.id, 
          userId, 
          accountType: 'bank',
          accountId: data.accountId || null,
          toAccountId: data.toAccountId || null,
          title: data.title || data.description || 'Transaction bancaire',
          description: data.description || '',
          amount: data.amount || 0,
          type: data.type || 'expense', // Assurer un type par défaut
          category: data.category || 'Autre',
          source: data.source || 'bank',
          date: data.date || data.createdAt || new Date(),
          createdAt: data.createdAt || new Date(),
          ...data 
        };
      });
      
      const mmTransactions = mmSnapshot.docs.map(doc => {
        const data = doc.data();
        // Mapper transactionType vers type standardisé
        let txType = 'expense';
        if (data.transactionType === 'deposit' || data.transactionType === 'income') {
          txType = 'income';
        } else if (data.transactionType === 'transfer') {
          txType = 'transfer';
        }
        
        return { 
          id: doc.id, 
          userId, 
          accountType: 'mobileMoney',
          accountId: null,
          toAccountId: null,
          title: data.description || 'Transaction Mobile Money',
          description: data.description || '',
          amount: data.amount || 0,
          type: txType,
          category: data.category || 'Mobile Money',
          source: data.provider || 'mobile_money',
          date: data.transactionDate || data.createdAt || new Date(),
          provider: data.provider,
          phoneNumber: data.phoneNumber,
          createdAt: data.createdAt || new Date(),
          ...data 
        };
      });
      
      allTransactions = [...bankTransactions, ...mmTransactions];
    } else {
      // Optimisation: Utiliser la collection racine 'transactions' pour l'admin view
      // Structure unifiée permet des requêtes globales plus efficaces
      const [txSnapshot, usersSnapshot] = await Promise.all([
        db.collection('transactions').limit(5000).get(),
        db.collection('users').limit(100).get(),
      ]);
      
      // Récupérer les transactions Mobile Money en parallèle
      const transactionPromises = usersSnapshot.docs.map(async (userDoc) => {
        const mmSnapshot = await userDoc.ref.collection('mobileMoneyTransactions').limit(50).get();

        // Filtrer les transactions bancaires pour cet utilisateur
        const userBankTxs = txSnapshot.docs
          .filter(doc => doc.data().userId === userDoc.id)
          .map(doc => {
            const data = doc.data();
            return {
              id: doc.id,
              userId: userDoc.id,
              accountType: 'bank',
              accountId: data.accountId || null,
              toAccountId: data.toAccountId || null,
              title: data.title || data.description || 'Transaction bancaire',
              description: data.description || '',
              amount: data.amount || 0,
              type: data.type || 'expense', // Assurer un type par défaut
              category: data.category || 'Autre',
              source: data.source || 'bank',
              date: data.date || data.createdAt || new Date(),
              createdAt: data.createdAt || new Date(),
            ...data
          };
        });
        
        const mmTxs = mmSnapshot.docs.map(doc => {
          const data = doc.data();
          // Mapper transactionType vers type standardisé
          let txType = 'expense';
          if (data.transactionType === 'deposit' || data.transactionType === 'income') {
            txType = 'income';
          } else if (data.transactionType === 'transfer') {
            txType = 'transfer';
          }
          
          return {
            id: doc.id, 
            userId: userDoc.id, 
            accountType: 'mobileMoney',
            accountId: null,
            toAccountId: null,
            title: data.description || 'Transaction Mobile Money',
            description: data.description || '',
            amount: data.amount || 0,
            type: txType,
            category: data.category || 'Mobile Money',
            source: data.provider || 'mobile_money',
            date: data.transactionDate || data.createdAt || new Date(),
            provider: data.provider,
            phoneNumber: data.phoneNumber,
            createdAt: data.createdAt || new Date(),
            ...data
          };
        });

        return [...userBankTxs, ...mmTxs];
      });

      allTransactions = (await Promise.all(transactionPromises)).flat();
    }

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
    const doc = await db.collection('users').doc(userId)
      .collection('transactions').doc(transactionId).get();

    if (!doc.exists) throw new AppError('Transaction introuvable', 404, 'TRANSACTION_NOT_FOUND');
    return { id: doc.id, userId, ...doc.data() };
  }

  async getTransactionStats({ startDate, endDate }) {
    const db = getDb();
    
    // Optimisation: Limiter le nombre d'utilisateurs pour les stats
    const usersSnapshot = await db.collection('users').limit(100).get();

    let totalIncome = 0, totalExpense = 0, totalTransfers = 0, count = 0;
    let mmIncome = 0, mmExpense = 0, mmCount = 0;
    const categoryBreakdown = {};
    const dailyVolume = {};

    // Récupérer les transactions en parallèle
    const statsPromises = usersSnapshot.docs.map(async (userDoc) => {
      const [txSnapshot, mmSnapshot] = await Promise.all([
        userDoc.ref.collection('transactions').limit(100).get(),
        userDoc.ref.collection('mobileMoneyTransactions').limit(100).get(),
      ]);

      let userIncome = 0, userExpense = 0, userTransfers = 0, userCount = 0;
      let userMmIncome = 0, userMmExpense = 0, userMmCount = 0;
      const userCategoryBreakdown = {};
      const userDailyVolume = {};

      // Transactions bancaires
      for (const txDoc of txSnapshot.docs) {
        const tx = txDoc.data();
        const txDate = toDate(tx.date);
        if (!txDate) continue;

        if (startDate && txDate < new Date(startDate)) continue;
        if (endDate && txDate > new Date(endDate)) continue;

        userCount++;
        const amount = tx.amount || 0;

        if (tx.type === 'income') userIncome += amount;
        else if (tx.type === 'expense') userExpense += amount;
        else if (tx.type === 'transfer') userTransfers += amount;

        const cat = tx.category || 'Autre';
        userCategoryBreakdown[cat] = (userCategoryBreakdown[cat] || 0) + amount;

        const dayKey = txDate.toISOString().split('T')[0];
        if (!userDailyVolume[dayKey]) userDailyVolume[dayKey] = { income: 0, expense: 0, count: 0 };
        userDailyVolume[dayKey].count++;
        if (tx.type === 'income') userDailyVolume[dayKey].income += amount;
        else if (tx.type === 'expense') userDailyVolume[dayKey].expense += amount;
      }
      
      // Transactions Mobile Money
      for (const mmDoc of mmSnapshot.docs) {
        const mm = mmDoc.data();
        const mmDate = toDate(mm.transactionDate || mm.createdAt);
        if (!mmDate) continue;

        if (startDate && mmDate < new Date(startDate)) continue;
        if (endDate && mmDate > new Date(endDate)) continue;

        userMmCount++;
        userCount++;
        const amount = mm.amount || 0;

        // Utiliser le champ type migré, avec fallback sur transactionType
        const mmType = mm.type || mm.transactionType || 'expense';
        if (mmType === 'income' || mmType === 'deposit') {
          userMmIncome += amount;
          userIncome += amount;
        } else if (mmType === 'transfer') {
          userTransfers += amount;
        } else {
          userMmExpense += amount;
          userExpense += amount;
        }

        const cat = mm.category || 'Mobile Money';
        userCategoryBreakdown[cat] = (userCategoryBreakdown[cat] || 0) + amount;

        const dayKey = mmDate.toISOString().split('T')[0];
        if (!userDailyVolume[dayKey]) userDailyVolume[dayKey] = { income: 0, expense: 0, count: 0 };
        userDailyVolume[dayKey].count++;
        if (mmType === 'income' || mmType === 'deposit') {
          userDailyVolume[dayKey].income += amount;
        } else if (mmType === 'transfer') {
          // Les transferts ne sont pas comptés dans income/expense pour le daily volume
        } else {
          userDailyVolume[dayKey].expense += amount;
        }
      }

      return {
        income: userIncome,
        expense: userExpense,
        transfers: userTransfers,
        count: userCount,
        mmIncome: userMmIncome,
        mmExpense: userMmExpense,
        mmCount: userMmCount,
        categoryBreakdown: userCategoryBreakdown,
        dailyVolume: userDailyVolume,
      };
    });

    const userStats = await Promise.all(statsPromises);

    // Agréger les stats
    userStats.forEach(stats => {
      totalIncome += stats.income;
      totalExpense += stats.expense;
      totalTransfers += stats.transfers;
      count += stats.count;
      mmIncome += stats.mmIncome;
      mmExpense += stats.mmExpense;
      mmCount += stats.mmCount;

      // Agréger category breakdown
      Object.entries(stats.categoryBreakdown).forEach(([cat, amount]) => {
        categoryBreakdown[cat] = (categoryBreakdown[cat] || 0) + amount;
      });

      // Agréger daily volume
      Object.entries(stats.dailyVolume).forEach(([dayKey, volume]) => {
        if (!dailyVolume[dayKey]) dailyVolume[dayKey] = { income: 0, expense: 0, count: 0 };
        dailyVolume[dayKey].income += volume.income;
        dailyVolume[dayKey].expense += volume.expense;
        dailyVolume[dayKey].count += volume.count;
      });
    });
    
    console.log(`📊 Stats: ${count} transactions (${count - mmCount} bancaires + ${mmCount} Mobile Money)`);
    console.log(`💰 Revenus: ${totalIncome} (dont ${mmIncome} MM)`);
    console.log(`💸 Dépenses: ${totalExpense} (dont ${mmExpense} MM)`);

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

    console.log('🔍 createTransaction a reçu les données:', JSON.stringify(data, null, 2));
    console.log('🔍 Vérification des champs requis:');
    console.log('  - userId:', !!userId, userId);
    console.log('  - title:', !!title, title);
    console.log('  - amount:', !!amount, amount);
    console.log('  - type:', !!type, type);

    if (!userId || !title || !amount || !type) {
      console.log('❌ Champs requis manquants');
      throw new AppError('Données manquantes: userId, title, amount, type sont requis', 400, 'MISSING_DATA');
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
      amount: parseFloat(amount),
      type, // income, expense, transfer
      category: category || 'Autre',
      source: source || 'manual',
      date: transactionDate,
      createdAt: now,
      updatedAt: now,
    };

    await transactionRef.set(transactionData);
    
    // Mettre à jour le solde du compte si accountId est fourni
    if (accountId) {
      // Essayer d'abord mobile_money_accounts
      let accountRef = db.collection('mobile_money_accounts').doc(accountId);
      let accountDoc = await accountRef.get();
      let isMobileMoney = accountDoc.exists;
      
      // Si pas trouvé, essayer bank_accounts
      if (!isMobileMoney) {
        accountRef = db.collection('bank_accounts').doc(accountId);
        accountDoc = await accountRef.get();
      }
      
      if (accountDoc.exists) {
        const accountData = accountDoc.data();
        const currentBalance = accountData.account?.balance || accountData.currentBalance || 0;
        
        // Validation du solde pour les dépenses
        if (type === 'expense' && currentBalance < parseFloat(amount)) {
          throw new AppError('Solde insuffisant pour cette transaction', 400, 'INSUFFICIENT_BALANCE');
        }
        
        const newBalance = type === 'income' 
          ? currentBalance + parseFloat(amount)
          : currentBalance - parseFloat(amount);
        
        // Mettre à jour selon la structure du compte
        if (accountData.account) {
          // Structure mobile_money_accounts ou bank_accounts
          await accountRef.update({
            'account.balance': newBalance,
            'account.lastSyncAt': now,
            updatedAt: now,
          });
        } else {
          // Structure legacy accounts
          await accountRef.update({
            currentBalance: newBalance,
            updatedAt: now,
          });
        }
        
        console.log(`✅ Solde mis à jour: ${currentBalance} -> ${newBalance} (${type})`);
      }
    }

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
