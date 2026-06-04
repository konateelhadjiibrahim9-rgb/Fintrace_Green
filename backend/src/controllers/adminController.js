const admin = require('firebase-admin');
const logger = require('../utils/logger');
const { getDb, getAuth } = require('../config/firebase');

class AdminController {
  // Dashboard principal
  async getDashboard(req, res) {
    try {
      const db = getDb();
      const now = new Date();
      const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
      
      // Statistiques utilisateurs
      const usersSnapshot = await db.collection('users').get();
      const totalUsers = usersSnapshot.size;
      
      const activeUsersSnapshot = await db.collection('users')
        .where('stats.lastActivityAt', '>=', thirtyDaysAgo)
        .get();
      const activeUsers = activeUsersSnapshot.size;
      
      // Statistiques ESG
      const avgCarbonFootprint = await this.getAverageCarbonFootprint();
      const avgESGScore = await this.getAverageESGScore();
      
      // Statistiques business
      const premiumUsersSnapshot = await db.collection('users')
        .where('subscription.plan', '==', 'premium')
        .where('subscription.status', '==', 'active')
        .get();
      const premiumUsers = premiumUsersSnapshot.size;
      
      // Transactions récentes
      const recentTransactionsSnapshot = await db.collection('transactions')
        .orderBy('createdAt', 'desc')
        .limit(10)
        .get();
      
      const recentTransactions = recentTransactionsSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Tendances
      const trends = await this.getTrends();
      
      res.json({
        success: true,
        data: {
          overview: {
            totalUsers,
            activeUsers,
            premiumUsers,
            activationRate: ((activeUsers / totalUsers) * 100).toFixed(1),
          },
          esgMetrics: {
            avgCarbonFootprint,
            avgESGScore,
            greenAdoptionRate: await this.getGreenAdoptionRate(),
          },
          businessMetrics: {
            revenue: await this.calculateRevenue(),
            conversionRate: await this.getConversionRate(),
            churnRate: await this.getChurnRate(),
          },
          recentTransactions,
          trends,
        },
      });
    } catch (error) {
      logger.error('Error getting admin dashboard:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors du chargement du dashboard',
      });
    }
  }

  // Utilisateurs
  async getUsers(req, res) {
    try {
      const { page = 1, limit = 20, segment, subscription, search } = req.query;
      const db = getDb();
      
      let query = db.collection('users');
      
      // Filtres
      if (segment) {
        query = query.where('segmentation.segment', '==', segment);
      }
      if (subscription) {
        query = query.where('subscription.plan', '==', subscription);
      }
      if (search) {
        // Recherche textuelle (implémentation simplifiée)
        query = query
          .where('profile.email', '>=', search)
          .where('profile.email', '<=', search + '\uf8ff');
      }
      
      // Pagination
      const offset = (page - 1) * limit;
      const snapshot = await query
        .orderBy('profile.createdAt', 'desc')
        .limit(limit)
        .offset(offset)
        .get();
      
      const users = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Total count pour pagination
      const totalSnapshot = await query.get();
      const total = totalSnapshot.size;
      
      res.json({
        success: true,
        data: {
          users,
          pagination: {
            page: parseInt(page),
            limit: parseInt(limit),
            total,
            pages: Math.ceil(total / limit),
          },
        },
      });
    } catch (error) {
      logger.error('Error getting users:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des utilisateurs',
      });
    }
  }

  // Détails utilisateur
  async getUserDetails(req, res) {
    try {
      const { userId } = req.params;
      const db = getDb();
      
      // Informations utilisateur
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        return res.status(404).json({
          success: false,
          error: 'Utilisateur non trouvé',
        });
      }
      
      const userData = userDoc.data();
      
      // Transactions récentes
      const transactionsSnapshot = await db.collection('transactions')
        .where('userId', '==', userId)
        .orderBy('date', 'desc')
        .limit(20)
        .get();
      
      const transactions = transactionsSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Scores ESG
      const esgScoresSnapshot = await db.collection('esg_scores')
        .where('userId', '==', userId)
        .orderBy('calculatedAt', 'desc')
        .limit(12)
        .get();
      
      const esgScores = esgScoresSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Empreinte carbone
      const carbonFootprintsSnapshot = await db.collection('carbon_footprints')
        .where('userId', '==', userId)
        .orderBy('period.startDate', 'desc')
        .limit(12)
        .get();
      
      const carbonFootprints = carbonFootprintsSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      res.json({
        success: true,
        data: {
          user: userData,
          transactions,
          esgScores,
          carbonFootprints,
        },
      });
    } catch (error) {
      logger.error('Error getting user details:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des détails utilisateur',
      });
    }
  }

  // Analytics ESG
  async getESGAnalytics(req, res) {
    try {
      const { period = 'monthly', startDate, endDate } = req.query;
      const db = getDb();
      
      let query = db.collection('analytics')
        .where('type', '==', 'esg_trends');
      
      if (period) {
        query = query.where('period.type', '==', period);
      }
      if (startDate && endDate) {
        query = query
          .where('period.startDate', '>=', new Date(startDate))
          .where('period.endDate', '<=', new Date(endDate));
      }
      
      const snapshot = await query
        .orderBy('period.startDate', 'desc')
        .limit(12)
        .get();
      
      const analytics = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Insights additionnels
      const insights = await this.generateESGInsights();
      
      res.json({
        success: true,
        data: {
          analytics,
          insights,
        },
      });
    } catch (error) {
      logger.error('Error getting ESG analytics:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des analytics ESG',
      });
    }
  }

  // Gestion des recommandations
  async getRecommendations(req, res) {
    try {
      const { status, category, userId } = req.query;
      const db = getDb();
      
      let query = db.collection('esg_recommendations');
      
      if (status) {
        query = query.where('interaction.accepted', '==', status === 'accepted');
      }
      if (category) {
        query = query.where('content.category', '==', category);
      }
      if (userId) {
        query = query.where('userId', '==', userId);
      }
      
      const snapshot = await query
        .orderBy('generatedAt', 'desc')
        .limit(50)
        .get();
      
      const recommendations = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Statistiques sur les recommandations
      const stats = await this.getRecommendationStats();
      
      res.json({
        success: true,
        data: {
          recommendations,
          stats,
        },
      });
    } catch (error) {
      logger.error('Error getting recommendations:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des recommandations',
      });
    }
  }

  // Configuration système
  async getSystemConfig(req, res) {
    try {
      const db = getDb();
      
      const configsSnapshot = await db.collection('system').get();
      const configs = {};
      
      configsSnapshot.forEach(doc => {
        configs[doc.id] = doc.data();
      });
      
      res.json({
        success: true,
        data: configs,
      });
    } catch (error) {
      logger.error('Error getting system config:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération de la configuration système',
      });
    }
  }

  async updateSystemConfig(req, res) {
    try {
      const { configId, config } = req.body;
      const db = getDb();
      const adminId = req.user.uid;
      
      await db.collection('system').doc(configId).set({
        ...config,
        updatedAt: new Date(),
        updatedBy: adminId,
      }, { merge: true });
      
      logger.info(`System config ${configId} updated by admin ${adminId}`);
      
      res.json({
        success: true,
        message: 'Configuration mise à jour avec succès',
      });
    } catch (error) {
      logger.error('Error updating system config:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la mise à jour de la configuration',
      });
    }
  }

  // Actions administrateur
  async suspendUser(req, res) {
    try {
      const { userId, reason } = req.body;
      const db = getDb();
      
      await db.collection('users').doc(userId).update({
        'subscription.status': 'suspended',
        'suspension': {
          reason,
          suspendedAt: new Date(),
          suspendedBy: req.user.uid,
        },
      });
      
      logger.info(`User ${userId} suspended by admin ${req.user.uid}`);
      
      res.json({
        success: true,
        message: 'Utilisateur suspendu avec succès',
      });
    } catch (error) {
      logger.error('Error suspending user:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la suspension de l\'utilisateur',
      });
    }
  }

  async sendNotification(req, res) {
    try {
      const { userIds, title, body, data } = req.body;
      const auth = getAuth();
      
      const notificationPromises = userIds.map(userId => 
        auth.sendNotification(userId, {
          notification: {
            title,
            body,
          },
          data: data || {},
        })
      );
      
      await Promise.all(notificationPromises);
      
      logger.info(`Notification sent to ${userIds.length} users by admin ${req.user.uid}`);
      
      res.json({
        success: true,
        message: 'Notifications envoyées avec succès',
      });
    } catch (error) {
      logger.error('Error sending notification:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de l\'envoi des notifications',
      });
    }
  }

  // Méthodes utilitaires privées
  async getAverageCarbonFootprint() {
    const db = getDb();
    const snapshot = await db.collection('carbon_footprints')
      .where('period.type', '==', 'monthly')
      .orderBy('calculatedAt', 'desc')
      .limit(100)
      .get();
    
    if (snapshot.empty) return 0;
    
    const total = snapshot.docs.reduce((sum, doc) => 
      sum + (doc.data().total?.carbonKg || 0), 0
    );
    
    return (total / snapshot.size).toFixed(2);
  }

  async getAverageESGScore() {
    const db = getDb();
    const snapshot = await db.collection('esg_scores')
      .where('period.type', '==', 'monthly')
      .orderBy('calculatedAt', 'desc')
      .limit(100)
      .get();
    
    if (snapshot.empty) return 0;
    
    const total = snapshot.docs.reduce((sum, doc) => 
      sum + (doc.data().scores?.overall?.score || 0), 0
    );
    
    return (total / snapshot.size).toFixed(1);
  }

  async getGreenAdoptionRate() {
    const db = getDb();
    const usersSnapshot = await db.collection('users')
      .where('esgPreferences.enableCarbonTracking', '==', true)
      .get();
    
    const totalUsersSnapshot = await db.collection('users').get();
    
    if (totalUsersSnapshot.empty) return 0;
    
    return ((usersSnapshot.size / totalUsersSnapshot.size) * 100).toFixed(1);
  }

  async calculateRevenue() {
    const db = getDb();
    const premiumUsersSnapshot = await db.collection('users')
      .where('subscription.plan', '==', 'premium')
      .where('subscription.status', '==', 'active')
      .get();
    
    // Prix premium: 3000 FCFA/mois
    const monthlyRevenue = premiumUsersSnapshot.size * 3000;
    
    return monthlyRevenue;
  }

  async getConversionRate() {
    const db = getDb();
    const totalUsersSnapshot = await db.collection('users').get();
    const premiumUsersSnapshot = await db.collection('users')
      .where('subscription.plan', '==', 'premium')
      .get();
    
    if (totalUsersSnapshot.empty) return 0;
    
    return ((premiumUsersSnapshot.size / totalUsersSnapshot.size) * 100).toFixed(1);
  }

  async getChurnRate() {
    // Implémentation simplifiée - calcul basé sur les utilisateurs désactivés
    const db = getDb();
    const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
    
    const churnedSnapshot = await db.collection('users')
      .where('subscription.status', '==', 'cancelled')
      .where('subscription.endDate', '>=', thirtyDaysAgo)
      .get();
    
    const totalSnapshot = await db.collection('users').get();
    
    if (totalSnapshot.empty) return 0;
    
    return ((churnedSnapshot.size / totalSnapshot.size) * 100).toFixed(1);
  }

  async getTrends() {
    const db = getDb();
    const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
    const sixtyDaysAgo = new Date(Date.now() - 60 * 24 * 60 * 60 * 1000);
    
    // Période actuelle
    const currentUsersSnapshot = await db.collection('users')
      .where('profile.createdAt', '>=', thirtyDaysAgo)
      .get();
    
    // Période précédente
    const previousUsersSnapshot = await db.collection('users')
      .where('profile.createdAt', '>=', sixtyDaysAgo)
      .where('profile.createdAt', '<', thirtyDaysAgo)
      .get();
    
    const currentNewUsers = currentUsersSnapshot.size;
    const previousNewUsers = previousUsersSnapshot.size;
    
    const growthRate = previousNewUsers > 0 
      ? ((currentNewUsers - previousNewUsers) / previousNewUsers * 100).toFixed(1)
      : 0;
    
    return {
      userGrowth: growthRate,
      newUsersThisMonth: currentNewUsers,
      newUsersLastMonth: previousNewUsers,
    };
  }

  async generateESGInsights() {
    const insights = [];
    
    // Insight 1: Tendance empreinte carbone
    const avgCarbon = await this.getAverageCarbonFootprint();
    if (avgCarbon > 15) {
      insights.push({
        type: 'opportunity',
        title: 'Réduction carbone possible',
        description: `L'empreinte carbone moyenne (${avgCarbon} kg) peut être réduite avec des recommandations ciblées`,
        priority: 'high',
      });
    }
    
    // Insight 2: Adoption ESG
    const adoptionRate = await this.getGreenAdoptionRate();
    if (adoptionRate < 50) {
      insights.push({
        type: 'trend',
        title: 'Adoption ESG à améliorer',
        description: `Seulement ${adoptionRate}% des utilisateurs ont activé le suivi ESG`,
        priority: 'medium',
      });
    }
    
    return insights;
  }

  async getRecommendationStats() {
    const db = getDb();
    
    const totalSnapshot = await db.collection('esg_recommendations').get();
    const acceptedSnapshot = await db.collection('esg_recommendations')
      .where('interaction.accepted', '==', true)
      .get();
    const viewedSnapshot = await db.collection('esg_recommendations')
      .where('interaction.viewed', '==', true)
      .get();
    
    return {
      total: totalSnapshot.size,
      accepted: acceptedSnapshot.size,
      viewed: viewedSnapshot.size,
      acceptanceRate: totalSnapshot.size > 0 
        ? ((acceptedSnapshot.size / totalSnapshot.size) * 100).toFixed(1)
        : 0,
      viewRate: totalSnapshot.size > 0
        ? ((viewedSnapshot.size / totalSnapshot.size) * 100).toFixed(1)
        : 0,
    };
  }
}

module.exports = new AdminController();
