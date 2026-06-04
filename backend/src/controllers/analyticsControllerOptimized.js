const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

class OptimizedAnalyticsController {
  // Dashboard analytics principal (version optimisée)
  async getDashboardAnalytics(req, res) {
    try {
      const { period = 'monthly', startDate, endDate } = req.query;
      const db = getDb();
      
      logger.info('Getting optimized dashboard analytics...');
      const startTime = Date.now();
      
      // 1. Récupération unique des utilisateurs
      const usersSnapshot = await db.collection('users').get();
      const allUsers = usersSnapshot.docs.map(doc => ({ uid: doc.id, ...doc.data() }));
      
      // 2. Filtrage des utilisateurs standards
      const standardUsers = allUsers.filter(user => 
        user.isAdmin !== true && 
        user.role !== 'admin' && 
        user.role !== 'super_admin' &&
        user.role !== 'superadmin' &&
        user.segmentation?.segment !== 'admin'
      );
      
      // 3. Métriques utilisateurs
      const totalUsers = standardUsers.length;
      const activeUsers = standardUsers.filter(user => user.isActive !== false).length;
      
      // 4. Métriques ESG
      const esgScores = standardUsers.map(user => user.stats?.esgScore || user.esgPreferences?.esgScore || 0).filter(score => score > 0);
      const avgESGScore = esgScores.length > 0 ? 
        (esgScores.reduce((sum, score) => sum + score, 0) / esgScores.length).toFixed(1) : 0;
      
      // 5. Récupération optimisée des transactions
      let totalTransactions = 0;
      let todayTransactions = 0;
      let totalRevenue = 0;
      let totalCarbonFootprint = 0;
      
      // Utiliser Promise.all pour paralléliser les requêtes
      const transactionPromises = standardUsers.map(async (user) => {
        try {
          const txSnapshot = await db.collection('users').doc(user.uid).collection('transactions').get();
          return txSnapshot.docs.map(doc => ({ ...doc.data(), userId: user.uid }));
        } catch (error) {
          logger.warn(`Error fetching transactions for user ${user.uid}:`, error.message);
          return [];
        }
      });
      
      // Attendre toutes les transactions en parallèle
      const allUserTransactions = await Promise.all(transactionPromises);
      const allTransactions = allUserTransactions.flat();
      
      // 6. Calcul des métriques de transactions
      const today = new Date();
      today.setHours(0, 0, 0, 0);
      
      allTransactions.forEach(tx => {
        totalTransactions++;
        totalRevenue += tx.amount || 0;
        totalCarbonFootprint += tx.carbonFootprint || 0;
        
        // Vérifier si transaction du jour
        if (tx.date) {
          let txDate;
          if (txDate.toDate && typeof txDate.toDate === 'function') {
            txDate = txDate.toDate();
          } else if (typeof tx.date === 'string') {
            txDate = new Date(tx.date);
          } else if (tx.date instanceof Date) {
            txDate = tx.date;
          }
          
          if (txDate && txDate >= today) {
            todayTransactions++;
          }
        }
      });
      
      // 7. Métriques d'abonnement (optimisées)
      const subscriptionsSnapshot = await db.collection('subscriptions').get();
      const subscriptions = subscriptionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      
      const activeSubscriptions = subscriptions.filter(sub => sub.status === 'active').length;
      const trialSubscriptions = subscriptions.filter(sub => sub.status === 'trial').length;
      const premiumSubscriptions = subscriptions.filter(sub => sub.tier === 'Premium' && sub.status === 'active').length;
      
      const revenue = subscriptions
        .filter(sub => sub.status === 'active')
        .reduce((sum, sub) => sum + (sub.price || 0), 0);
      
      // 8. Métriques ESG avancées
      const esgMetrics = {
        totalESGScores: esgScores.length,
        avgESGScore: parseFloat(avgESGScore),
        totalCarbonFootprint,
        carbonPerUser: totalUsers > 0 ? (totalCarbonFootprint / totalUsers).toFixed(2) : 0
      };
      
      // 9. Tendances (simplifiées)
      const trends = {
        userGrowth: totalUsers > 0 ? ((activeUsers / totalUsers) * 100).toFixed(1) : 0,
        transactionGrowth: totalTransactions > 0 ? ((todayTransactions / totalTransactions) * 100).toFixed(1) : 0,
        revenueGrowth: revenue > 0 ? ((totalRevenue / revenue) * 100).toFixed(1) : 0
      };
      
      const endTime = Date.now();
      const processingTime = endTime - startTime;
      
      logger.info(`Optimized dashboard analytics completed in ${processingTime}ms`);
      
      res.json({
        success: true,
        data: {
          period,
          timestamp: new Date().toISOString(),
          processingTime: `${processingTime}ms`,
          users: {
            total: totalUsers,
            active: activeUsers,
            growth: trends.userGrowth
          },
          transactions: {
            total: totalTransactions,
            today: todayTransactions,
            revenue: totalRevenue,
            growth: trends.transactionGrowth
          },
          esg: esgMetrics,
          business: {
            activeSubscriptions,
            trialSubscriptions,
            premiumSubscriptions,
            revenue,
            growth: trends.revenueGrowth
          },
          trends
        }
      });
      
    } catch (error) {
      logger.error('Error in optimized dashboard analytics:', error);
      throw new AppError('Erreur lors de la récupération des analytics', 500, 'ANALYTICS_ERROR');
    }
  }
  
  // Méthode pour le cache des résultats
  async getCachedDashboardAnalytics(req, res) {
    try {
      // Implémenter Redis cache ici
      const cacheKey = 'dashboard_analytics';
      
      // Pour l'instant, utiliser la méthode optimisée
      return this.getDashboardAnalytics(req, res);
    } catch (error) {
      throw new AppError('Erreur lors de la récupération des analytics', 500, 'ANALYTICS_ERROR');
    }
  }
}

module.exports = new OptimizedAnalyticsController();
