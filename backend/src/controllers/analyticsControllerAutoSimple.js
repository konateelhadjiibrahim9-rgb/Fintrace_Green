const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

class SimpleAnalyticsController {
  // Récupérer les analytics du dashboard avec calcul simple
  async getDashboardAnalytics(req, res) {
    try {
      const { period = 'monthly', startDate, endDate } = req.query;
      const db = getDb();
      
      logger.info('Récupération des analytics simples du dashboard...');
      
      // Récupérer les comptes de base directement depuis les collections
      const [usersSnapshot, adminsSnapshot, subscriptionsSnapshot, auditLogsSnapshot] = await Promise.all([
        db.collection('users').get(),
        db.collection('admins').get(),
        db.collection('subscriptions').get(),
        db.collection('admin_audit_logs').get()
      ]);
      
      const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      const admins = adminsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      const subscriptions = subscriptionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      const auditLogs = auditLogsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      
      // Récupérer et calculer les transactions
      let totalTransactions = 0;
      let totalIncome = 0;
      let totalExpense = 0;
      let todayTransactions = 0;
      let thisMonthTransactions = 0;
      
      const today = new Date();
      today.setHours(0, 0, 0, 0);
      
      const thisMonth = new Date();
      thisMonth.setDate(1);
      thisMonth.setHours(0, 0, 0, 0);
      
      // Parcourir toutes les transactions de tous les utilisateurs
      for (const user of users) {
        const transactionsSnapshot = await db.collection('users')
          .doc(user.id)
          .collection('transactions')
          .get();
        
        const userTransactions = transactionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
        
        userTransactions.forEach(tx => {
          totalTransactions++;
          
          const amount = tx.amount || 0;
          const txDate = tx.date ? (tx.date.toDate ? tx.date.toDate() : new Date(tx.date)) : new Date();
          
          if (tx.type === 'income') {
            totalIncome += amount;
          } else if (tx.type === 'expense') {
            totalExpense += amount;
          }
          
          if (txDate >= today) {
            todayTransactions++;
          }
          
          if (txDate >= thisMonth) {
            thisMonthTransactions++;
          }
        });
      }
      
      // Filtrer les utilisateurs actifs
      const activeUsers = users.filter(user => user.isActive !== false);
      const newUsersThisMonth = users.filter(user => {
        if (!user.createdAt) return false;
        const createdDate = user.createdAt.toDate ? user.createdAt.toDate() : new Date(user.createdAt);
        const thisMonth = new Date();
        thisMonth.setDate(1);
        thisMonth.setHours(0, 0, 0, 0);
        return createdDate >= thisMonth;
      });
      
      // Filtrer les abonnements actifs
      const activeSubscriptions = subscriptions.filter(sub => sub.status === 'active');
      
      const response = {
        success: true,
        data: {
          period,
          timestamp: new Date().toISOString(),
          calculationMethod: 'simple',
          users: {
            total: users.length,
            active: activeUsers.length,
            newThisMonth: newUsersThisMonth.length,
            growth: users.length > 0 ? ((newUsersThisMonth.length / users.length) * 100).toFixed(1) : 0
          },
          subscriptions: {
            total: subscriptions.length,
            active: activeSubscriptions.length,
            trial: subscriptions.filter(sub => sub.status === 'trial').length,
            premiumActive: subscriptions.filter(sub => sub.plan === 'premium' && sub.status === 'active').length,
            basicActive: subscriptions.filter(sub => sub.plan === 'basic' && sub.status === 'active').length,
            revenue: activeSubscriptions.reduce((sum, sub) => sum + (sub.amount || 0), 0),
            growth: subscriptions.length > 0 ? ((activeSubscriptions.length / subscriptions.length) * 100).toFixed(1) : 0
          },
          transactions: {
            total: totalTransactions,
            today: todayTransactions,
            thisMonth: thisMonthTransactions,
            revenue: totalIncome,
            expenses: totalExpense,
            netFlow: totalIncome - totalExpense,
            growth: thisMonthTransactions > 0 ? ((thisMonthTransactions / totalTransactions) * 100).toFixed(1) : 0
          },
          esg: {
            totalESGScores: 0,
            avgESGScore: 0,
            totalCarbonFootprint: 0,
            carbonPerUser: users.length > 0 ? 0 : 0
          },
          business: {
            activeSubscriptions: activeSubscriptions.length,
            trialSubscriptions: subscriptions.filter(sub => sub.status === 'trial').length,
            premiumSubscriptions: subscriptions.filter(sub => sub.plan === 'premium' && sub.status === 'active').length,
            basicSubscriptions: subscriptions.filter(sub => sub.plan === 'basic' && sub.status === 'active').length,
            revenue: activeSubscriptions.reduce((sum, sub) => sum + (sub.amount || 0), 0),
            growth: subscriptions.length > 0 ? ((activeSubscriptions.length / subscriptions.length) * 100).toFixed(1) : 0
          },
          trends: {
            userGrowth: users.length > 0 ? ((newUsersThisMonth.length / users.length) * 100).toFixed(1) : 0,
            subscriptionGrowth: subscriptions.length > 0 ? ((activeSubscriptions.length / subscriptions.length) * 100).toFixed(1) : 0,
            transactionGrowth: 0,
            revenueGrowth: 0
          }
        }
      };
      
      logger.info(`Analytics simples du dashboard livrées en ${Date.now() - Date.now()}ms`);
      res.json(response);
      
    } catch (error) {
      logger.error('Erreur dans les analytics simples du dashboard:', error);
      throw new AppError('Erreur lors de la récupération des analytics', 500, 'ANALYTICS_ERROR');
    }
  }
}

module.exports = new SimpleAnalyticsController();
