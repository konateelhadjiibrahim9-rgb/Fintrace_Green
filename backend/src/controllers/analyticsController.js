const admin = require('firebase-admin');
const logger = require('../utils/logger');
const { getDb } = require('../config/firebase');

class AnalyticsController {
  // Dashboard analytics principal
  async getDashboardAnalytics(req, res) {
    try {
      const { period = 'monthly', startDate, endDate } = req.query;
      const db = getDb();
      
      // Déterminer la période
      let dateFilter = {};
      if (period === 'daily') {
        const today = new Date();
        const startOfDay = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        dateFilter = {
          startDate: startOfDay,
          endDate: today,
        };
      } else if (period === 'weekly') {
        const today = new Date();
        const startOfWeek = new Date(today.getTime() - 7 * 24 * 60 * 60 * 1000);
        dateFilter = {
          startDate: startOfWeek,
          endDate: today,
        };
      } else if (period === 'monthly') {
        const today = new Date();
        const startOfMonth = new Date(today.getFullYear(), today.getMonth(), 1);
        dateFilter = {
          startDate: startOfMonth,
          endDate: today,
        };
      } else if (startDate && endDate) {
        dateFilter = {
          startDate: new Date(startDate),
          endDate: new Date(endDate),
        };
      }

      // Métriques utilisateurs
      const userMetrics = await this.getUserMetrics(dateFilter);
      
      // Métriques ESG
      const esgMetrics = await this.getESGMetrics(dateFilter);
      
      // Métriques business
      const businessMetrics = await this.getBusinessMetrics(dateFilter);
      
      // Métriques Mobile Money
      const mobileMoneyMetrics = await this.getMobileMoneyMetrics(dateFilter);
      
      // Tendances
      const trends = await this.getTrends(dateFilter);

      res.json({
        success: true,
        data: {
          period: dateFilter,
          userMetrics,
          esgMetrics,
          businessMetrics,
          mobileMoneyMetrics,
          trends,
          generatedAt: new Date(),
        },
      });
    } catch (error) {
      logger.error('Error getting dashboard analytics:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des analytics',
      });
    }
  }

  // Analytics ESG détaillés
  async getESGAnalytics(req, res) {
    try {
      const { period = 'monthly', segment, granularity = 'daily' } = req.query;
      const db = getDb();
      
      // Récupérer les scores ESG
      let query = db.collection('esg_scores')
        .where('period.type', '==', granularity);
      
      if (period !== 'all') {
        const now = new Date();
        let startDate;
        
        switch (period) {
          case 'last_7_days':
            startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
            break;
          case 'last_30_days':
            startDate = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
            break;
          case 'last_90_days':
            startDate = new Date(now.getTime() - 90 * 24 * 60 * 60 * 1000);
            break;
          default:
            startDate = new Date(now.getFullYear(), now.getMonth(), 1);
        }
        
        query = query.where('calculatedAt', '>=', startDate);
      }
      
      const scoresSnapshot = await query.order('calculatedAt', 'desc').get();
      
      // Agréger les données
      const esgData = this.aggregateESGData(scoresSnapshot.docs);
      
      // Segment analytics
      const segmentAnalytics = segment ? 
        await this.getSegmentESGAnalytics(segment, period) : 
        await this.getAllSegmentsESGAnalytics(period);

      // Insights ESG
      const insights = await this.generateESGInsights(esgData);

      res.json({
        success: true,
        data: {
          esgData,
          segmentAnalytics,
          insights,
          period,
          granularity,
          dataPoints: scoresSnapshot.size,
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

  // Analytics des transactions
  async getTransactionAnalytics(req, res) {
    try {
      const { period = 'monthly', category, provider, type } = req.query;
      const db = getDb();
      
      let query = db.collection('transactions');
      
      // Filtre de période
      const now = new Date();
      let startDate;
      
      switch (period) {
        case 'today':
          startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate());
          break;
        case 'this_week':
          startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
          break;
        case 'this_month':
          startDate = new Date(now.getFullYear(), now.getMonth(), 1);
          break;
        case 'this_year':
          startDate = new Date(now.getFullYear(), 0, 1);
          break;
        default:
          startDate = new Date(now.getFullYear(), now.getMonth(), 1);
      }
      
      query = query.where('date', '>=', startDate).where('date', '<=', now);
      
      // Filtres additionnels
      if (category) {
        query = query.where('category', '==', category);
      }
      if (provider) {
        query = query.where('source.provider', '==', provider);
      }
      if (type) {
        query = query.where('type', '==', type);
      }
      
      const transactionsSnapshot = await query.get();
      
      // Analyser les transactions
      const transactionData = this.analyzeTransactions(transactionsSnapshot.docs);

      res.json({
        success: true,
        data: {
          ...transactionData,
          period,
          filters: { category, provider, type },
          totalTransactions: transactionsSnapshot.size,
        },
      });
    } catch (error) {
      logger.error('Error getting transaction analytics:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des analytics de transactions',
      });
    }
  }

  // Analytics des recommandations
  async getRecommendationAnalytics(req, res) {
    try {
      const { period = 'monthly', status, category } = req.query;
      const db = getDb();
      
      let query = db.collection('esg_recommendations');
      
      // Filtre de période
      const now = new Date();
      let startDate;
      
      switch (period) {
        case 'last_7_days':
          startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
          break;
        case 'last_30_days':
          startDate = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
          break;
        default:
          startDate = new Date(now.getFullYear(), now.getMonth(), 1);
      }
      
      query = query.where('generatedAt', '>=', startDate);
      
      if (status) {
        query = query.where('interaction.accepted', '==', status === 'accepted');
      }
      if (category) {
        query = query.where('content.category', '==', category);
      }
      
      const recommendationsSnapshot = await query.get();
      
      // Analyser les recommandations
      const recommendationData = this.analyzeRecommendations(recommendationsSnapshot.docs);

      res.json({
        success: true,
        data: {
          ...recommendationData,
          period,
          filters: { status, category },
          totalRecommendations: recommendationsSnapshot.size,
        },
      });
    } catch (error) {
      logger.error('Error getting recommendation analytics:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des analytics de recommandations',
      });
    }
  }

  // Rapports personnalisés
  async getCustomReport(req, res) {
    try {
      const { reportType, metrics, filters, format = 'json' } = req.body;
      const db = getDb();
      
      let reportData = {};
      
      switch (reportType) {
        case 'user_engagement':
          reportData = await this.generateUserEngagementReport(filters);
          break;
        case 'esg_performance':
          reportData = await this.generateESGPerformanceReport(filters);
          break;
        case 'revenue_analysis':
          reportData = await this.generateRevenueAnalysisReport(filters);
          break;
        case 'carbon_impact':
          reportData = await this.generateCarbonImpactReport(filters);
          break;
        default:
          throw new Error('Report type not supported');
      }
      
      // Ajouter les métadonnées du rapport
      const report = {
        id: `report_${Date.now()}`,
        type: reportType,
        generatedAt: new Date(),
        generatedBy: req.user.uid,
        filters,
        metrics,
        data: reportData,
        format,
      };
      
      // Sauvegarder le rapport
      await db.collection('analytics_reports').add(report);
      
      res.json({
        success: true,
        data: report,
      });
    } catch (error) {
      logger.error('Error generating custom report:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la génération du rapport personnalisé',
      });
    }
  }

  // Méthodes utilitaires privées
  
  async getUserMetrics(dateFilter) {
    const db = getDb();
    
    // Total utilisateurs
    const totalUsersSnapshot = await db.collection('users').get();
    const totalUsers = totalUsersSnapshot.size;
    
    // Utilisateurs actifs
    const activeUsersSnapshot = await db.collection('users')
      .where('stats.lastActivityAt', '>=', dateFilter.startDate)
      .get();
    const activeUsers = activeUsersSnapshot.size;
    
    // Nouveaux utilisateurs
    const newUsersSnapshot = await db.collection('users')
      .where('profile.createdAt', '>=', dateFilter.startDate)
      .get();
    const newUsers = newUsersSnapshot.size;
    
    // Utilisateurs par segment
    const segmentData = {};
    const segments = ['young_professional', 'student', 'merchant', 'family_head'];
    
    for (const segment of segments) {
      const segmentSnapshot = await db.collection('users')
        .where('segmentation.segment', '==', segment)
        .get();
      segmentData[segment] = segmentSnapshot.size;
    }
    
    return {
      totalUsers,
      activeUsers,
      newUsers,
      activationRate: totalUsers > 0 ? ((activeUsers / totalUsers) * 100).toFixed(1) : 0,
      segmentDistribution: segmentData,
    };
  }

  async getESGMetrics(dateFilter) {
    const db = getDb();
    
    // Score ESG moyen
    const esgScoresSnapshot = await db.collection('esg_scores')
      .where('calculatedAt', '>=', dateFilter.startDate)
      .get();
    
    let totalESGScore = 0;
    let totalEnvironmentalScore = 0;
    let totalSocialScore = 0;
    let totalGovernanceScore = 0;
    
    esgScoresSnapshot.forEach(doc => {
      const scores = doc.data().scores;
      totalESGScore += scores.overall.score;
      totalEnvironmentalScore += scores.environmental.score;
      totalSocialScore += scores.social.score;
      totalGovernanceScore += scores.governance.score;
    });
    
    const avgESGScore = esgScoresSnapshot.size > 0 ? 
      (totalESGScore / esgScoresSnapshot.size).toFixed(1) : 0;
    const avgEnvironmentalScore = esgScoresSnapshot.size > 0 ? 
      (totalEnvironmentalScore / esgScoresSnapshot.size).toFixed(1) : 0;
    const avgSocialScore = esgScoresSnapshot.size > 0 ? 
      (totalSocialScore / esgScoresSnapshot.size).toFixed(1) : 0;
    const avgGovernanceScore = esgScoresSnapshot.size > 0 ? 
      (totalGovernanceScore / esgScoresSnapshot.size).toFixed(1) : 0;
    
    // Empreinte carbone moyenne
    const carbonSnapshot = await db.collection('carbon_footprints')
      .where('calculatedAt', '>=', dateFilter.startDate)
      .get();
    
    let totalCarbonKg = 0;
    carbonSnapshot.forEach(doc => {
      totalCarbonKg += doc.data().total?.carbonKg || 0;
    });
    
    const avgCarbonFootprint = carbonSnapshot.size > 0 ? 
      (totalCarbonKg / carbonSnapshot.size).toFixed(2) : 0;
    
    // Taux d'adoption ESG
    const esgEnabledSnapshot = await db.collection('users')
      .where('esgPreferences.enableCarbonTracking', '==', true)
      .get();
    
    const totalUsersSnapshot = await db.collection('users').get();
    const esgAdoptionRate = totalUsersSnapshot.size > 0 ? 
      ((esgEnabledSnapshot.size / totalUsersSnapshot.size) * 100).toFixed(1) : 0;
    
    return {
      avgESGScore,
      avgEnvironmentalScore,
      avgSocialScore,
      avgGovernanceScore,
      avgCarbonFootprint,
      esgAdoptionRate,
      totalCarbonOffset: totalCarbonKg,
    };
  }

  async getBusinessMetrics(dateFilter) {
    const db = getDb();
    
    // Utilisateurs premium
    const premiumUsersSnapshot = await db.collection('users')
      .where('subscription.plan', '==', 'premium')
      .where('subscription.status', '==', 'active')
      .get();
    const premiumUsers = premiumUsersSnapshot.size;
    
    // Revenue (calculé)
    const monthlyRevenue = premiumUsers * 3000; // 3000 FCFA/mois par utilisateur premium
    
    // Taux de conversion
    const totalUsersSnapshot = await db.collection('users').get();
    const conversionRate = totalUsersSnapshot.size > 0 ? 
      ((premiumUsers / totalUsersSnapshot.size) * 100).toFixed(1) : 0;
    
    // Churn (simplifié)
    const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
    const churnedSnapshot = await db.collection('users')
      .where('subscription.status', '==', 'cancelled')
      .where('subscription.endDate', '>=', thirtyDaysAgo)
      .get();
    
    const churnRate = totalUsersSnapshot.size > 0 ? 
      ((churnedSnapshot.size / totalUsersSnapshot.size) * 100).toFixed(1) : 0;
    
    return {
      premiumUsers,
      monthlyRevenue,
      conversionRate,
      churnRate,
      arpu: totalUsersSnapshot.size > 0 ? (monthlyRevenue / totalUsersSnapshot.size).toFixed(0) : 0,
    };
  }

  async getMobileMoneyMetrics(dateFilter) {
    const db = getDb();
    
    // Comptes Mobile Money
    const accountsSnapshot = await db.collection('mobile_money_accounts').get();
    
    // Distribution par provider
    const providerDistribution = {};
    const providers = ['orange_money', 'mtn_money', 'moov_money'];
    
    for (const provider of providers) {
      const providerSnapshot = await db.collection('mobile_money_accounts')
        .where('provider', '==', provider)
        .get();
      providerDistribution[provider] = providerSnapshot.size;
    }
    
    // Transactions Mobile Money
    const transactionsSnapshot = await db.collection('transactions')
      .where('source.type', '==', 'mobile_money')
      .where('date', '>=', dateFilter.startDate)
      .get();
    
    let totalAmount = 0;
    const transactionsByProvider = {};
    
    transactionsSnapshot.forEach(doc => {
      const transaction = doc.data();
      totalAmount += Math.abs(transaction.amount);
      
      const provider = transaction.source.provider;
      if (!transactionsByProvider[provider]) {
        transactionsByProvider[provider] = { count: 0, amount: 0 };
      }
      transactionsByProvider[provider].count += 1;
      transactionsByProvider[provider].amount += Math.abs(transaction.amount);
    });
    
    return {
      totalAccounts: accountsSnapshot.size,
      providerDistribution,
      totalTransactions: transactionsSnapshot.size,
      totalAmount,
      averageTransactionAmount: transactionsSnapshot.size > 0 ? 
        (totalAmount / transactionsSnapshot.size).toFixed(0) : 0,
      transactionsByProvider,
    };
  }

  async getTrends(dateFilter) {
    // Comparaison avec la période précédente
    const previousPeriod = {
      startDate: new Date(dateFilter.startDate.getTime() - (dateFilter.endDate - dateFilter.startDate)),
      endDate: dateFilter.startDate,
    };
    
    const currentMetrics = await this.getUserMetrics(dateFilter);
    const previousMetrics = await this.getUserMetrics(previousPeriod);
    
    const userGrowth = previousMetrics.totalUsers > 0 ? 
      ((currentMetrics.newUsers - previousMetrics.newUsers) / previousMetrics.newUsers * 100).toFixed(1) : 0;
    
    return {
      userGrowth,
      periodComparison: {
        current: dateFilter,
        previous: previousPeriod,
      },
    };
  }

  aggregateESGData(scoresDocs) {
    const aggregated = {
      overall: { scores: [], trend: 'stable', average: 0 },
      environmental: { scores: [], trend: 'stable', average: 0 },
      social: { scores: [], trend: 'stable', average: 0 },
      governance: { scores: [], trend: 'stable', average: 0 },
    };
    
    scoresDocs.forEach(doc => {
      const scores = doc.data().scores;
      const date = doc.data().calculatedAt.toDate();
      
      aggregated.overall.scores.push({ value: scores.overall.score, date });
      aggregated.environmental.scores.push({ value: scores.environmental.score, date });
      aggregated.social.scores.push({ value: scores.social.score, date });
      aggregated.governance.scores.push({ value: scores.governance.score, date });
    });
    
    // Calculer les moyennes et tendances
    Object.keys(aggregated).forEach(key => {
      const data = aggregated[key];
      if (data.scores.length > 0) {
        data.average = data.scores.reduce((sum, item) => sum + item.value, 0) / data.scores.length;
        
        // Calcul de tendance simple
        if (data.scores.length >= 2) {
          const recent = data.scores.slice(-3);
          const older = data.scores.slice(-6, -3);
          
          if (recent.length >= 2 && older.length >= 2) {
            const recentAvg = recent.reduce((sum, item) => sum + item.value, 0) / recent.length;
            const olderAvg = older.reduce((sum, item) => sum + item.value, 0) / older.length;
            
            const change = ((recentAvg - olderAvg) / olderAvg) * 100;
            if (change > 5) data.trend = 'improving';
            else if (change < -5) data.trend = 'declining';
            else data.trend = 'stable';
          }
        }
      }
    });
    
    return aggregated;
  }

  analyzeTransactions(transactionsDocs) {
    const analysis = {
      totalAmount: 0,
      transactionCount: transactionsDocs.length,
      averageAmount: 0,
      byCategory: {},
      byType: { income: { count: 0, amount: 0 }, expense: { count: 0, amount: 0 } },
      byProvider: {},
      dailyStats: {},
    };
    
    transactionsDocs.forEach(doc => {
      const transaction = doc.data();
      const amount = Math.abs(transaction.amount);
      const category = transaction.category || 'Autre';
      const type = transaction.type;
      const provider = transaction.source?.provider || 'unknown';
      const date = transaction.date.toDate().toDateString();
      
      analysis.totalAmount += amount;
      
      // Par catégorie
      if (!analysis.byCategory[category]) {
        analysis.byCategory[category] = { count: 0, amount: 0 };
      }
      analysis.byCategory[category].count += 1;
      analysis.byCategory[category].amount += amount;
      
      // Par type
      if (analysis.byType[type]) {
        analysis.byType[type].count += 1;
        analysis.byType[type].amount += amount;
      }
      
      // Par provider
      if (!analysis.byProvider[provider]) {
        analysis.byProvider[provider] = { count: 0, amount: 0 };
      }
      analysis.byProvider[provider].count += 1;
      analysis.byProvider[provider].amount += amount;
      
      // Par jour
      if (!analysis.dailyStats[date]) {
        analysis.dailyStats[date] = { count: 0, amount: 0 };
      }
      analysis.dailyStats[date].count += 1;
      analysis.dailyStats[date].amount += amount;
    });
    
    analysis.averageAmount = transactionsDocs.length > 0 ? 
      (analysis.totalAmount / transactionsDocs.length).toFixed(0) : 0;
    
    return analysis;
  }

  analyzeRecommendations(recommendationsDocs) {
    const analysis = {
      totalRecommendations: recommendationsDocs.length,
      acceptanceRate: 0,
      viewRate: 0,
      byCategory: {},
      byType: {},
      byStatus: { accepted: 0, viewed: 0, dismissed: 0, pending: 0 },
      averageRelevanceScore: 0,
    };
    
    let totalAccepted = 0;
    let totalViewed = 0;
    let totalRelevanceScore = 0;
    
    recommendationsDocs.forEach(doc => {
      const recommendation = doc.data();
      const category = recommendation.content?.category || 'unknown';
      const type = recommendation.type || 'unknown';
      const interaction = recommendation.interaction || {};
      
      // Par catégorie
      if (!analysis.byCategory[category]) {
        analysis.byCategory[category] = { count: 0, accepted: 0 };
      }
      analysis.byCategory[category].count += 1;
      if (interaction.accepted) analysis.byCategory[category].accepted += 1;
      
      // Par type
      if (!analysis.byType[type]) {
        analysis.byType[type] = { count: 0, accepted: 0 };
      }
      analysis.byType[type].count += 1;
      if (interaction.accepted) analysis.byType[type].accepted += 1;
      
      // Par statut
      if (interaction.accepted) {
        analysis.byStatus.accepted += 1;
        totalAccepted += 1;
      }
      if (interaction.viewed) {
        analysis.byStatus.viewed += 1;
        totalViewed += 1;
      }
      if (interaction.dismissed) {
        analysis.byStatus.dismissed += 1;
      }
      if (!interaction.viewed && !interaction.accepted && !interaction.dismissed) {
        analysis.byStatus.pending += 1;
      }
      
      // Score de pertinence
      if (recommendation.personalization?.relevanceScore) {
        totalRelevanceScore += recommendation.personalization.relevanceScore;
      }
    });
    
    analysis.acceptanceRate = recommendationsDocs.length > 0 ? 
      ((totalAccepted / recommendationsDocs.length) * 100).toFixed(1) : 0;
    analysis.viewRate = recommendationsDocs.length > 0 ? 
      ((totalViewed / recommendationsDocs.length) * 100).toFixed(1) : 0;
    analysis.averageRelevanceScore = recommendationsDocs.length > 0 ? 
      (totalRelevanceScore / recommendationsDocs.length).toFixed(2) : 0;
    
    return analysis;
  }

  async generateESGInsights(esgData) {
    const insights = [];
    
    // Insight sur les scores ESG
    if (esgData.overall.average < 60) {
      insights.push({
        type: 'alert',
        title: 'Score ESG faible',
        description: `Le score ESG moyen est de ${esgData.overall.average.toFixed(1)}/100. Des actions d'amélioration sont nécessaires.`,
        priority: 'high',
        recommendations: ['Renforcer les recommandations ESG', 'Sensibiliser les utilisateurs'],
      });
    }
    
    // Insight sur les tendances
    Object.keys(esgData).forEach(key => {
      const data = esgData[key];
      if (data.trend === 'declining') {
        insights.push({
          type: 'trend',
          title: `Baisse du score ${key}`,
          description: `Le score ${key} est en baisse. Une analyse des causes est recommandée.`,
          priority: 'medium',
          recommendations: ['Analyser les facteurs de baisse', 'Proposer des solutions ciblées'],
        });
      }
    });
    
    return insights;
  }
}

module.exports = AnalyticsController;
