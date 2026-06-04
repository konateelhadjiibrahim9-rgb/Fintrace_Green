const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

class OptimizedTransactionService {
  async getAllTransactions({ page = 1, limit = 20, search, type, category, startDate, endDate, userId, sortBy = 'date', order = 'desc' }) {
    const db = getDb();
    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));

    let allTransactions = [];

    if (userId) {
      // Récupération pour un utilisateur spécifique
      const snapshot = await db.collection('users').doc(userId)
        .collection('transactions').get();
      allTransactions = snapshot.docs.map(doc => ({ id: doc.id, userId, ...doc.data() }));
    } else {
      // Récupération optimisée pour tous les utilisateurs
      const usersSnapshot = await db.collection('users').get();
      
      // Utiliser Promise.all pour paralléliser les requêtes
      const transactionPromises = usersSnapshot.docs.map(async (userDoc) => {
        try {
          const txSnapshot = await userDoc.ref.collection('transactions').get();
          return txSnapshot.docs.map(doc => ({ 
            id: doc.id, 
            userId: userDoc.id, 
            ...doc.data() 
          }));
        } catch (error) {
          logger.warn(`Error fetching transactions for user ${userDoc.id}:`, error.message);
          return [];
        }
      });
      
      // Attendre toutes les transactions en parallèle
      const allUserTransactions = await Promise.all(transactionPromises);
      allTransactions = allUserTransactions.flat();
    }

    // Fonction utilitaire pour convertir les dates
    const toDate = (dateValue) => {
      if (!dateValue) return null;
      if (dateValue.toDate && typeof dateValue.toDate === 'function') {
        return dateValue.toDate();
      }
      if (typeof dateValue === 'string') {
        return new Date(dateValue);
      }
      if (dateValue instanceof Date) {
        return dateValue;
      }
      return null;
    };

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

    // Search
    if (search) {
      const s = String(search).toLowerCase();
      allTransactions = allTransactions.filter(t => 
        (t.description || '').toLowerCase().includes(s) ||
        (t.category || '').toLowerCase().includes(s) ||
        (t.type || '').toLowerCase().includes(s)
      );
    }

    const total = allTransactions.length;
    const offset = (page - 1) * limit;
    const paginated = allTransactions.slice(offset, offset + limit);

    return {
      transactions: paginated,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
        hasNext: page < Math.ceil(total / limit),
        hasPrev: page > 1
      }
    };
  }

  async getTransactionStats() {
    const db = getDb();
    
    try {
      // Récupération optimisée des transactions
      const usersSnapshot = await db.collection('users').get();
      
      const transactionPromises = usersSnapshot.docs.map(async (userDoc) => {
        try {
          const txSnapshot = await userDoc.ref.collection('transactions').get();
          return txSnapshot.docs.map(doc => ({ ...doc.data() }));
        } catch (error) {
          logger.warn(`Error fetching transactions for user ${userDoc.id}:`, error.message);
          return [];
        }
      });
      
      const allUserTransactions = await Promise.all(transactionPromises);
      const allTransactions = allUserTransactions.flat();
      
      // Calcul des statistiques
      const totalTransactions = allTransactions.length;
      const totalIncome = allTransactions
        .filter(t => t.type === 'income')
        .reduce((sum, t) => sum + (t.amount || 0), 0);
      const totalExpense = allTransactions
        .filter(t => t.type === 'expense')
        .reduce((sum, t) => sum + (t.amount || 0), 0);
      const totalTransfers = allTransactions
        .filter(t => t.type === 'transfer')
        .reduce((sum, t) => sum + (t.amount || 0), 0);
      
      const netFlow = totalIncome - totalExpense;
      
      // Répartition par catégorie
      const categoryBreakdown = {};
      allTransactions.forEach(t => {
        const category = t.category || 'other';
        categoryBreakdown[category] = (categoryBreakdown[category] || 0) + (t.amount || 0);
      });
      
      // Volume quotidien (derniers 30 jours)
      const dailyVolume = {};
      const today = new Date();
      for (let i = 29; i >= 0; i--) {
        const date = new Date(today);
        date.setDate(date.getDate() - i);
        date.setHours(0, 0, 0, 0);
        const dateKey = date.toISOString().split('T')[0];
        dailyVolume[dateKey] = 0;
      }
      
      allTransactions.forEach(t => {
        if (t.date) {
          let txDate;
          if (t.date.toDate && typeof t.date.toDate === 'function') {
            txDate = t.date.toDate();
          } else if (typeof t.date === 'string') {
            txDate = new Date(t.date);
          } else if (t.date instanceof Date) {
            txDate = t.date;
          }
          
          if (txDate) {
            const dateKey = txDate.toISOString().split('T')[0];
            if (dailyVolume[dateKey] !== undefined) {
              dailyVolume[dateKey] += t.amount || 0;
            }
          }
        }
      });
      
      return {
        totalTransactions,
        totalIncome,
        totalExpense,
        totalTransfers,
        netFlow,
        categoryBreakdown,
        dailyVolume
      };
      
    } catch (error) {
      logger.error('Error in getTransactionStats:', error);
      throw new AppError('Erreur lors de la récupération des statistiques de transactions', 500, 'TRANSACTION_STATS_ERROR');
    }
  }
}

module.exports = new OptimizedTransactionService();
