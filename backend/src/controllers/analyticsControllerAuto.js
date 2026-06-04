const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

class AutoAnalyticsController {
  // Service de calcul automatique des compteurs
  async calculateCounters() {
    try {
      const db = getDb();
      const countersRef = db.collection('counters');
      
      logger.info('Calculating automatic counters...');
      
      // 1. Calcul des compteurs utilisateurs
      const usersSnapshot = await db.collection('users').get();
      const allUsers = usersSnapshot.docs.map(doc => ({ uid: doc.id, ...doc.data() }));
      
      // Filtrer les utilisateurs standards (exclure les admins pour certains comptes)
      const standardUsers = allUsers.filter(user => 
        user.isAdmin !== true && 
        user.role !== 'admin' && 
        user.role !== 'super_admin' &&
        user.role !== 'superadmin' &&
        user.segmentation?.segment !== 'admin'
      );
      
      const totalUsers = standardUsers.length;
      const activeUsers = standardUsers.filter(user => user.isActive !== false).length;
      const inactiveUsers = totalUsers - activeUsers;
      
      // Calcul des nouveaux utilisateurs ce mois
      const thisMonth = new Date();
      thisMonth.setDate(1);
      thisMonth.setHours(0, 0, 0, 0);
      
      const newUsersThisMonth = standardUsers.filter(user => {
        if (!user.createdAt) return false;
        const createdDate = user.createdAt.toDate ? user.createdAt.toDate() : new Date(user.createdAt);
        return createdDate >= thisMonth;
      }).length;
      
      // 2. Calcul des compteurs abonnements
      const subscriptionsSnapshot = await db.collection('subscriptions').get();
      const subscriptions = subscriptionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      
      const totalSubscriptions = subscriptions.length;
      const activeSubscriptions = subscriptions.filter(sub => sub.status === 'active').length;
      const trialSubscriptions = subscriptions.filter(sub => sub.status === 'trial').length;
      const cancelledSubscriptions = subscriptions.filter(sub => sub.status === 'cancelled').length;
      const expiredSubscriptions = subscriptions.filter(sub => sub.status === 'expired').length;
      const suspendedSubscriptions = subscriptions.filter(sub => sub.status === 'suspended').length;
      
      const premiumActive = subscriptions.filter(sub => sub.tier === 'Premium' && sub.status === 'active').length;
      const basicActive = subscriptions.filter(sub => sub.tier === 'Basic' && sub.status === 'active').length;
      
      const revenue = subscriptions
        .filter(sub => sub.status === 'active')
        .reduce((sum, sub) => sum + (sub.price || 0), 0);
      
      // 3. Calcul des compteurs transactions
      let totalTransactions = 0;
      let todayTransactions = 0;
      let thisMonthTransactions = 0;
      let totalRevenue = 0;
      let totalExpenses = 0;
      
      const today = new Date();
      today.setHours(0, 0, 0, 0);
      
      // Parcourir les transactions de tous les utilisateurs
      for (const user of standardUsers) {
        try {
          const txSnapshot = await db.collection('users').doc(user.uid).collection('transactions').get();
          const userTransactions = txSnapshot.docs.map(doc => ({ ...doc.data() }));
          
          userTransactions.forEach(tx => {
            totalTransactions++;
            totalRevenue += tx.type === 'income' ? (tx.amount || 0) : 0;
            totalExpenses += tx.type === 'expense' ? (tx.amount || 0) : 0;
            
            // Transactions du jour
            if (tx.date) {
              let txDate;
              if (tx.date.toDate && typeof tx.date.toDate === 'function') {
                txDate = tx.date.toDate();
              } else if (typeof tx.date === 'string') {
                txDate = new Date(tx.date);
              } else if (tx.date instanceof Date) {
                txDate = tx.date;
              }
              
              if (txDate) {
                if (txDate >= today) {
                  todayTransactions++;
                }
                if (txDate >= thisMonth) {
                  thisMonthTransactions++;
                }
              }
            }
          });
        } catch (error) {
          logger.warn(`Error fetching transactions for user ${user.uid}:`, error.message);
        }
      }
      
      const netFlow = totalRevenue - totalExpenses;
      
      // 4. Mettre à jour les compteurs
      const counters = {
        users: {
          total: totalUsers,
          active: activeUsers,
          inactive: inactiveUsers,
          newThisMonth: newUsersThisMonth,
          growthRate: totalUsers > 0 ? ((newUsersThisMonth / totalUsers) * 100).toFixed(2) : 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'automatic'
        },
        subscriptions: {
          total: totalSubscriptions,
          active: activeSubscriptions,
          trial: trialSubscriptions,
          cancelled: cancelledSubscriptions,
          expired: expiredSubscriptions,
          suspended: suspendedSubscriptions,
          premiumActive: premiumActive,
          basicActive: basicActive,
          revenue: revenue,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'automatic'
        },
        transactions: {
          total: totalTransactions,
          today: todayTransactions,
          thisMonth: thisMonthTransactions,
          revenue: totalRevenue,
          expenses: totalExpenses,
          netFlow: netFlow,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'automatic'
        },
        system: {
          lastRecalculation: new Date().toISOString(),
          calculationTime: Date.now(),
          version: '1.0.0',
          autoCalculation: true
        }
      };
      
      // Sauvegarder les compteurs
      await countersRef.doc('current').set(counters);
      
      logger.info('Counters calculated and updated successfully');
      return counters;
      
    } catch (error) {
      logger.error('Error calculating counters:', error);
      throw new AppError('Erreur lors du calcul des compteurs', 500, 'COUNTER_CALCULATION_ERROR');
    }
  }

  // Dashboard analytics avec compteurs automatiques
  async getDashboardAnalytics(req, res) {
    try {
      const { period = 'monthly', startDate, endDate } = req.query;
      const db = getDb();
      
      logger.info('Getting dashboard analytics with automatic counters...');
      
      // Essayer de récupérer les compteurs d'abord
      let counters;
      try {
        const countersDoc = await db.collection('counters').doc('current').get();
        if (countersDoc.exists) {
          counters = countersDoc.data();
          logger.info('Using cached counters');
        } else {
          logger.info('No cached counters found, calculating...');
          counters = await this.calculateCounters();
        }
      } catch (error) {
        logger.warn('Error getting cached counters, calculating new ones:', error.message);
        counters = await this.calculateCounters();
      }
      
      // Vérifier si les compteurs sont à jour (moins de 5 minutes)
      const now = Date.now();
      const lastUpdate = new Date(counters.system?.lastRecalculation || 0).getTime();
      const ageMinutes = (now - lastUpdate) / (1000 * 60);
      
      if (ageMinutes > 5 || !counters.users) {
        logger.info('Counters are stale, recalculating...');
        try {
          counters = await this.calculateCounters();
        } catch (calcError) {
          logger.warn('Counter calculation failed, using defaults:', calcError.message);
          // Use default counters if calculation fails
          counters = {
            users: { total: 0, active: 0, newThisMonth: 0 },
            subscriptions: { total: 0, active: 0, trial: 0, premiumActive: 0, basicActive: 0, revenue: 0 },
            transactions: { total: 0, today: 0, thisMonth: 0, revenue: 0, expenses: 0, netFlow: 0 },
            system: { lastRecalculation: new Date().toISOString() }
          };
        }
      }
      
      // Calculer les tendances
      const trends = {
        userGrowth: counters.users.growthRate || 0,
        subscriptionGrowth: counters.subscriptions.total > 0 ? 
          ((counters.subscriptions.active / counters.subscriptions.total) * 100).toFixed(1) : 0,
        transactionGrowth: counters.transactions.total > 0 ? 
          ((counters.transactions.today / counters.transactions.total) * 100).toFixed(1) : 0,
        revenueGrowth: counters.subscriptions.revenue > 0 ? 
          ((counters.transactions.revenue / counters.subscriptions.revenue) * 100).toFixed(1) : 0
      };
      
      // Métriques ESG
      const esgMetrics = {
        totalESGScores: 0, // À calculer si nécessaire
        avgESGScore: 0, // À calculer si nécessaire
        totalCarbonFootprint: 0, // À calculer si nécessaire
        carbonPerUser: counters.users.total > 0 ? 0 : 0
      };
      
      const response = {
        success: true,
        data: {
          period,
          timestamp: new Date().toISOString(),
          lastUpdated: counters.system?.lastRecalculation,
          calculationMethod: 'automatic',
          users: {
            total: counters.users.total || 0,
            active: counters.users.active || 0,
            newThisMonth: counters.users.newThisMonth || 0,
            growth: trends.userGrowth
          },
          subscriptions: {
            total: counters.subscriptions.total || 0,
            active: counters.subscriptions.active || 0,
            trial: counters.subscriptions.trial || 0,
            premiumActive: counters.subscriptions.premiumActive || 0,
            basicActive: counters.subscriptions.basicActive || 0,
            revenue: counters.subscriptions.revenue || 0,
            growth: trends.subscriptionGrowth
          },
          transactions: {
            total: counters.transactions.total || 0,
            today: counters.transactions.today || 0,
            thisMonth: counters.transactions.thisMonth || 0,
            revenue: counters.transactions.revenue || 0,
            expenses: counters.transactions.expenses || 0,
            netFlow: counters.transactions.netFlow || 0,
            growth: trends.transactionGrowth
          },
          esg: esgMetrics,
          business: {
            activeSubscriptions: counters.subscriptions.active || 0,
            trialSubscriptions: counters.subscriptions.trial || 0,
            premiumSubscriptions: counters.subscriptions.premiumActive || 0,
            basicSubscriptions: counters.subscriptions.basicActive || 0,
            revenue: counters.subscriptions.revenue || 0,
            growth: trends.revenueGrowth
          },
          trends
        }
      };
      
      logger.info(`Dashboard analytics delivered in ${Date.now() - now}ms`);
      res.json(response);
      
    } catch (error) {
      logger.error('Error in auto dashboard analytics:', error);
      throw new AppError('Erreur lors de la récupération des analytics', 500, 'ANALYTICS_ERROR');
    }
  }

  // Endpoint pour forcer le recalcul des compteurs
  async recalculateCounters(req, res) {
    try {
      logger.info('Manual counter recalculation requested');
      
      const counters = await this.calculateCounters();
      
      res.json({
        success: true,
        message: 'Compteurs recalculés avec succès',
        data: {
          recalculatedAt: new Date().toISOString(),
          counters: counters
        }
      });
      
    } catch (error) {
      logger.error('Error in manual counter recalculation:', error);
      throw new AppError('Erreur lors du recalcul des compteurs', 500, 'COUNTER_RECALCULATION_ERROR');
    }
  }

  // Endpoint pour réinitialiser les compteurs à zéro
  async resetCounters(req, res) {
    try {
      const db = getDb();
      
      const zeroCounters = {
        users: {
          total: 0,
          active: 0,
          inactive: 0,
          newThisMonth: 0,
          growthRate: 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'manual_reset'
        },
        subscriptions: {
          total: 0,
          active: 0,
          trial: 0,
          cancelled: 0,
          expired: 0,
          suspended: 0,
          premiumActive: 0,
          basicActive: 0,
          revenue: 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'manual_reset'
        },
        transactions: {
          total: 0,
          today: 0,
          thisMonth: 0,
          revenue: 0,
          expenses: 0,
          netFlow: 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'manual_reset'
        },
        system: {
          resetDate: new Date().toISOString(),
          resetBy: req.user?.email || 'unknown',
          version: '1.0.0',
          autoCalculation: true
        }
      };
      
      await db.collection('counters').doc('current').set(zeroCounters);
      
      logger.info('Counters reset to zero manually');
      
      res.json({
        success: true,
        message: 'Compteurs réinitialisés à zéro',
        data: {
          resetAt: new Date().toISOString(),
          counters: zeroCounters
        }
      });
      
    } catch (error) {
      logger.error('Error resetting counters:', error);
      throw new AppError('Erreur lors de la réinitialisation des compteurs', 500, 'COUNTER_RESET_ERROR');
    }
  }

  // Endpoint pour obtenir l'état des compteurs
  async getCountersStatus(req, res) {
    try {
      const db = getDb();
      const countersDoc = await db.collection('counters').doc('current').get();
      
      if (!countersDoc.exists) {
        return res.json({
          success: true,
          data: {
            status: 'not_initialized',
            message: 'Les compteurs ne sont pas encore initialisés'
          }
        });
      }
      
      const counters = countersDoc.data();
      const now = Date.now();
      const lastUpdate = new Date(counters.system?.lastRecalculation || 0).getTime();
      const ageMinutes = (now - lastUpdate) / (1000 * 60);
      
      res.json({
        success: true,
        data: {
          status: ageMinutes > 5 ? 'stale' : 'fresh',
          ageMinutes: Math.round(ageMinutes),
          lastUpdate: counters.system?.lastRecalculation,
          calculationMethod: counters.users?.calculationMethod || 'unknown',
          autoCalculation: counters.system?.autoCalculation || false,
          counters: counters
        }
      });
      
    } catch (error) {
      logger.error('Error getting counters status:', error);
      throw new AppError('Erreur lors de la récupération du statut des compteurs', 500, 'COUNTER_STATUS_ERROR');
    }
  }
}

module.exports = new AutoAnalyticsController();
