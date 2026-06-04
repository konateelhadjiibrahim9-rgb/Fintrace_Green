const { getDb } = require('../config/firebase');
const logger = require('../utils/logger');
const cache = require('../utils/cache');
const transactionService = require('./transaction.service');

function toDate(val) {
  if (!val) return null;
  if (val instanceof Date) return val;
  if (typeof val === 'string') {
    const d = new Date(val);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (val.toDate && typeof val.toDate === 'function') {
    // Firestore Timestamp
    const d = val.toDate();
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (typeof val === 'object' && typeof val._seconds === 'number') {
    const d = new Date(val._seconds * 1000);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  return null;
}

function toDateKey(val) {
  const d = toDate(val);
  if (!d) return null;
  return d.toISOString().split('T')[0];
}

class AnalyticsService {
  async getDashboardStats() {
    const cacheKey = cache.generateKey('dashboard_stats', {});
    
    return cache.withCache(cacheKey, async () => {
      const db = getDb();

      // Users stats - Optimisé avec requêtes filtrées
      const now = new Date();
      const firstDayOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);
      const today = new Date().toISOString().split('T')[0];

      // Récupérer tous les utilisateurs pour filtrer les admins côté serveur
      // Firestore ne permet pas de faire NOT IN sur les rôles avec count()
      const usersSnap = await db.collection('users').get();
      
      // Filtrer pour exclure les administrateurs (séparation des rôles)
      const regularUsers = usersSnap.docs.filter(doc => {
        const data = doc.data();
        const role = data.role || 'user';
        return !['admin', 'superadmin', 'super_admin'].includes(role);
      });
      
      const totalUsers = regularUsers.length;
      const activeUsers = regularUsers.filter(doc => {
        const data = doc.data();
        return (data.status === 'active' || data.status === undefined) && data.isActive !== false;
      }).length;
      const suspendedUsers = regularUsers.filter(doc => {
        const data = doc.data();
        return data.status === 'suspended' || data.isActive === false;
      }).length;
      const newUsersThisMonth = regularUsers.filter(doc => {
        const data = doc.data();
        const createdAt = data.createdAt;
        if (!createdAt) return false;
        const created = createdAt.toDate ? createdAt.toDate() : new Date(createdAt);
        return created >= firstDayOfMonth;
      }).length;

      logger.info(`[Analytics] Users stats (sans admins): total=${totalUsers}, active=${activeUsers}, suspended=${suspendedUsers}, newThisMonth=${newUsersThisMonth}`);

      // Subscriptions stats - Optimisé avec requêtes filtrées
      let activeSubs = 0;
      let premiumUsers = 0;
      let trialUsers = 0;
      let totalRevenue = 0;
      const PREMIUM_PRICE = 3000; // Prix fixe de l'abonnement Premium en FCFA
      try {
        const [activeSubsSnap, premiumSubsSnap, trialSubsSnap] = await Promise.all([
          db.collection('subscriptions').where('status', 'in', ['active', 'trial']).count().get(),
          db.collection('subscriptions').where('status', 'in', ['active', 'trial']).where('tier', 'in', ['premium', 'Premium']).count().get(),
          db.collection('subscriptions').where('status', '==', 'trial').count().get(),
        ]);

        activeSubs = activeSubsSnap.data().count;
        premiumUsers = premiumSubsSnap.data().count;
        trialUsers = trialSubsSnap.data().count;
        
        // Calculer le revenu total: nombre d'abonnements Premium actifs × 3000 F
        totalRevenue = premiumUsers * PREMIUM_PRICE;
      } catch (e) {
        logger.warn('Subscriptions analytics skipped:', e.message);
      }

      // Transactions stats - Utiliser le service de transactions avec la logique de catégorisation correcte
      let totalTransactions = 0;
      let totalVolume = 0;
      let todayTransactions = 0;
      let totalIncome = 0;
      let totalExpense = 0;

      try {
        const txStats = await transactionService.getTransactionStats({});
        totalTransactions = txStats.totalTransactions || 0;
        totalVolume = txStats.netFlow || 0;
        totalIncome = txStats.totalIncome || 0;
        totalExpense = txStats.totalExpense || 0;
        
        // Calculer les transactions d'aujourd'hui
        const todayKey = new Date().toISOString().split('T')[0];
        if (txStats.dailyVolume && txStats.dailyVolume[todayKey]) {
          todayTransactions = txStats.dailyVolume[todayKey].count || 0;
        }
      } catch (e) {
        logger.warn('Transactions analytics skipped:', e.message);
      }

      logger.info(`[Analytics] Final stats: users=${totalUsers}, transactions=${totalTransactions}, revenue=${totalRevenue}`);

      return {
        users: {
          total: totalUsers,
          active: activeUsers,
          suspended: suspendedUsers,
          newThisMonth: newUsersThisMonth,
          conversionRate: totalUsers > 0 ? ((premiumUsers / totalUsers) * 100).toFixed(1) : 0,
          premium: premiumUsers,
          trial: trialUsers,
        },
        subscriptions: {
          active: activeSubs,
          premium: premiumUsers,
          trial: trialUsers,
          revenue: totalRevenue,
        },
        transactions: {
          total: totalTransactions,
          today: todayTransactions,
          totalVolume,
          totalIncome,
          totalExpense,
          averagePerUser: totalUsers > 0 ? Math.round(totalTransactions / totalUsers) : 0,
        },
        business: {
          totalRevenue: totalRevenue,
          activeSubscriptions: activeSubs,
          trialSubscriptions: trialUsers,
          premiumSubscriptions: premiumUsers,
        },
      };
    }, 3 * 60 * 1000); // Cache de 3 minutes pour les stats dashboard
  }

  async getUserGrowth({ period = '30d' }) {
    const db = getDb();
    const usersSnap = await db.collection('users').get();
    const users = usersSnap.docs.map(d => d.data());

    const days = parseInt(period) || 30;
    const startDate = new Date();
    startDate.setDate(startDate.getDate() - days);

    const dailyGrowth = {};
    for (let i = 0; i <= days; i++) {
      const date = new Date(startDate);
      date.setDate(date.getDate() + i);
      const key = date.toISOString().split('T')[0];
      dailyGrowth[key] = 0;
    }

    users.forEach(u => {
      const day = toDateKey(u.createdAt);
      if (day && dailyGrowth[day] !== undefined) dailyGrowth[day]++;
    });

    return Object.entries(dailyGrowth).map(([date, count]) => ({ date, count }));
  }

  async getRevenueReport({ period = '30d' }) {
    const db = getDb();
    const PREMIUM_PRICE = 3000; // Prix fixe de l'abonnement Premium en FCFA
    
    let subs = [];
    try {
      const subsSnap = await db.collection('subscriptions').get();
      subs = subsSnap.docs.map(d => d.data());
    } catch (e) {
      logger.warn('Revenue analytics skipped:', e.message);
    }

    const days = parseInt(period) || 30;
    const startDate = new Date();
    startDate.setDate(startDate.getDate() - days);

    const dailyRevenue = {};
    for (let i = 0; i <= days; i++) {
      const date = new Date(startDate);
      date.setDate(date.getDate() + i);
      const key = date.toISOString().split('T')[0];
      dailyRevenue[key] = 0;
    }

    // Calculer le revenu basé sur les abonnements Premium actifs × 3000 FCFA
    // Distribution uniforme sur la période pour le graphique
    const premiumActiveSubs = subs.filter(s => 
      s.status === 'active' && (s.tier === 'premium' || s.tier === 'Premium')
    );
    
    const totalRevenue = premiumActiveSubs.length * PREMIUM_PRICE;
    const dailyRevenueAmount = totalRevenue / days;
    
    // Distribuer le revenu uniformément sur la période
    Object.keys(dailyRevenue).forEach(key => {
      dailyRevenue[key] = Math.round(dailyRevenueAmount);
    });

    return {
      totalRevenue,
      dailyRevenue: Object.entries(dailyRevenue).map(([date, amount]) => ({ date, amount })),
    };
  }

  async getSystemHealth() {
    const db = getDb();
    const now = new Date();

    // Check Firestore connectivity
    let firestoreStatus = 'ok';
    try {
      await db.collection('_health_check').doc('ping').set({ timestamp: now.toISOString() });
      await db.collection('_health_check').doc('ping').delete();
    } catch {
      firestoreStatus = 'error';
    }

    return {
      status: firestoreStatus === 'ok' ? 'healthy' : 'degraded',
      timestamp: now.toISOString(),
      services: {
        firestore: firestoreStatus,
        api: 'ok',
      },
      uptime: process.uptime(),
      memory: process.memoryUsage(),
    };
  }
}

module.exports = new AnalyticsService();
