const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');

/**
 * Service d'analyse comportementale type PostHog/Amplitude
 * Analyse les parcours utilisateurs, funnels, heatmaps et points de douleur
 */
class BehaviorAnalysisService {
  /**
   * Analyser les parcours utilisateurs
   */
  async analyzeUserFlows(startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    // Récupérer toutes les sessions
    const sessionsSnapshot = await db.collection('user_sessions')
      .where('startTime', '>=', startTimestamp)
      .where('startTime', '<=', endTimestamp)
      .get();

    const sessions = sessionsSnapshot.docs.map(doc => doc.data());
    
    if (sessions.length === 0) {
      return {
        totalFlows: 0,
        averageEventsPerFlow: 0,
        bounceRate: 0,
        commonPaths: [],
      };
    }

    // Analyser les parcours
    const pathCounts = {};
    let totalEvents = 0;

    sessions.forEach(session => {
      const path = session.pages?.join(' → ') || 'unknown';
      pathCounts[path] = (pathCounts[path] || 0) + 1;
      totalEvents += session.events || 0;
    });

    // Calculer les statistiques
    const totalFlows = sessions.length;
    const averageEventsPerFlow = totalEvents / totalFlows;
    const bounceRate = sessions.filter(s => (s.pageViews || 0) === 1).length / totalFlows * 100;

    // Identifier les parcours les plus courants
    const commonPaths = Object.entries(pathCounts)
      .map(([path, count]) => ({
        path,
        count,
        percentage: Math.round((count / totalFlows) * 100),
      }))
      .sort((a, b) => b.count - a.count)
      .slice(0, 10);

    return {
      totalFlows,
      averageEventsPerFlow: Math.round(averageEventsPerFlow * 10) / 10,
      bounceRate: Math.round(bounceRate * 10) / 10,
      commonPaths,
    };
  }

  /**
   * Analyser un funnel de conversion
   */
  async analyzeFunnel(steps, startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    // Récupérer les événements pour la période
    const eventsSnapshot = await db.collection('user_events')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const events = eventsSnapshot.docs.map(doc => doc.data());
    
    // Grouper les événements par utilisateur
    const userEvents = {};
    events.forEach(event => {
      const userId = event.userId;
      if (!userEvents[userId]) {
        userEvents[userId] = [];
      }
      userEvents[userId].push(event);
    });

    // Analyser le funnel
    const funnelSteps = steps.map((step, index) => {
      const stepUsers = new Set();
      
      Object.values(userEvents).forEach(userEventList => {
        const hasStep = userEventList.some(event => 
          event.eventType === step.eventType && 
          event.properties?.page === step.page
        );
        if (hasStep) {
          stepUsers.add(userEventList[0].userId);
        }
      });

      return {
        step: step.name,
        users: stepUsers.size,
        conversionRate: index === 0 ? 100 : Math.round((stepUsers.size / Object.keys(userEvents).length) * 100),
      };
    });

    // Calculer les taux de conversion entre étapes
    const funnelWithRates = funnelSteps.map((step, index) => ({
      ...step,
      dropOffRate: index === 0 ? 0 : Math.round((1 - step.users / funnelSteps[index - 1].users) * 100),
    }));

    return {
      totalUsers: Object.keys(userEvents).length,
      steps: funnelWithRates,
      overallConversionRate: funnelSteps[funnelSteps.length - 1].conversionRate,
    };
  }

  /**
   * Analyser les heatmaps d'une page
   */
  async analyzeHeatmap(page, startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    // Récupérer les événements de clic pour la page
    const clicksSnapshot = await db.collection('user_events')
      .where('eventType', '==', 'click')
      .where('properties.page', '==', page)
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const clicks = clicksSnapshot.docs.map(doc => doc.data());
    
    if (clicks.length === 0) {
      return {
        page,
        totalClicks: 0,
        hotZones: [],
        coldZones: [],
      };
    }

    // Agréger les clics par élément
    const elementClicks = {};
    clicks.forEach(click => {
      const elementId = click.properties?.elementId || 'unknown';
      elementClicks[elementId] = (elementClicks[elementId] || 0) + 1;
    });

    // Identifier les zones chaudes et froides
    const sortedElements = Object.entries(elementClicks)
      .map(([elementId, count]) => ({ elementId, count }))
      .sort((a, b) => b.count - a.count);

    const hotZones = sortedElements.slice(0, 5);
    const coldZones = sortedElements.slice(-5).reverse();

    return {
      page,
      totalClicks: clicks.length,
      hotZones,
      coldZones,
    };
  }

  /**
   * Identifier les points de douleur
   */
  async identifyPainPoints(startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    // Récupérer les erreurs
    const errorsSnapshot = await db.collection('user_events')
      .where('eventType', '==', 'error')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const errors = errorsSnapshot.docs.map(doc => doc.data());

    // Récupérer les actions échouées
    const actionsSnapshot = await db.collection('action_outcomes')
      .where('status', '==', 'failure')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const failedActions = actionsSnapshot.docs.map(doc => doc.data());

    const painPoints = [];

    // Analyser les erreurs fréquentes
    const errorTypes = {};
    errors.forEach(error => {
      const type = error.properties?.errorType || 'unknown';
      errorTypes[type] = (errorTypes[type] || 0) + 1;
    });

    Object.entries(errorTypes).forEach(([type, count]) => {
      if (count > 5) {
        painPoints.push({
          type: 'error',
          severity: count > 20 ? 'high' : 'medium',
          description: `Erreur "${type}" survenue ${count} fois`,
          recommendation: 'Investiguer la cause racine et implémenter une correction',
        });
      }
    });

    // Analyser les actions échouées
    const actionTypes = {};
    failedActions.forEach(action => {
      const type = action.actionType || 'unknown';
      actionTypes[type] = (actionTypes[type] || 0) + 1;
    });

    Object.entries(actionTypes).forEach(([type, count]) => {
      if (count > 5) {
        painPoints.push({
          type: 'action_failure',
          severity: count > 20 ? 'high' : 'medium',
          description: `Action "${type}" échouée ${count} fois`,
          recommendation: 'Améliorer la gestion des erreurs et l\'UX pour cette action',
        });
      }
    });

    // Analyser les temps de chargement élevés
    const performanceSnapshot = await db.collection('performance_metrics')
      .where('metricName', '==', 'page_load_time')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const performanceMetrics = performanceSnapshot.docs.map(doc => doc.data());
    const slowPages = {};

    performanceMetrics.forEach(metric => {
      const page = metric.metadata?.page || 'unknown';
      if (metric.value > 3000) { // Plus de 3 secondes
        slowPages[page] = (slowPages[page] || 0) + 1;
      }
    });

    Object.entries(slowPages).forEach(([page, count]) => {
      if (count > 5) {
        painPoints.push({
          type: 'performance',
          severity: count > 20 ? 'high' : 'medium',
          description: `Page "${page}" lente (${count} occurrences > 3s)`,
          recommendation: 'Optimiser le chargement de cette page',
        });
      }
    });

    return painPoints;
  }

  /**
   * Segmenter les utilisateurs
   */
  async segmentUsers(criteria) {
    const db = getDb();
    const usersSnapshot = await db.collection('users').get();
    const users = usersSnapshot.docs.map(doc => doc.data());

    const segments = {
      highEngagement: [],
      mediumEngagement: [],
      lowEngagement: [],
      premium: [],
      standard: [],
    };

    users.forEach(user => {
      // Segmentation par engagement
      const stats = user.stats || {};
      const totalTransactions = stats.totalTransactions || 0;
      
      if (totalTransactions > 50) {
        segments.highEngagement.push(user.id);
      } else if (totalTransactions > 10) {
        segments.mediumEngagement.push(user.id);
      } else {
        segments.lowEngagement.push(user.id);
      }

      // Segmentation par abonnement
      if (user.subscription === 'premium') {
        segments.premium.push(user.id);
      } else {
        segments.standard.push(user.id);
      }
    });

    return {
      totalUsers: users.length,
      segments: {
        highEngagement: { count: segments.highEngagement.length, percentage: Math.round((segments.highEngagement.length / users.length) * 100) },
        mediumEngagement: { count: segments.mediumEngagement.length, percentage: Math.round((segments.mediumEngagement.length / users.length) * 100) },
        lowEngagement: { count: segments.lowEngagement.length, percentage: Math.round((segments.lowEngagement.length / users.length) * 100) },
        premium: { count: segments.premium.length, percentage: Math.round((segments.premium.length / users.length) * 100) },
        standard: { count: segments.standard.length, percentage: Math.round((segments.standard.length / users.length) * 100) },
      },
    };
  }

  /**
   * Générer des recommandations d'amélioration
   */
  async generateRecommendations(startDate, endDate) {
    const painPoints = await this.identifyPainPoints(startDate, endDate);
    const userFlows = await this.analyzeUserFlows(startDate, endDate);

    const recommendations = [];

    // Recommandations basées sur les points de douleur
    painPoints.forEach(point => {
      if (point.severity === 'high') {
        recommendations.push({
          category: 'bug_fix',
          priority: 'high',
          action: `Corriger ${point.type}`,
          details: point.description,
          expectedImpact: 'Réduction des erreurs et amélioration de l\'UX',
        });
      }
    });

    // Recommandations basées sur les parcours utilisateurs
    if (userFlows.bounceRate > 50) {
      recommendations.push({
        category: 'ux',
        priority: 'high',
        action: 'Réduire le bounce rate',
        details: `Taux de rebond élevé (${userFlows.bounceRate}%)`,
        expectedImpact: 'Augmentation de l\'engagement utilisateur',
      });
    }

    if (userFlows.averageEventsPerFlow < 5) {
      recommendations.push({
        category: 'engagement',
        priority: 'medium',
        action: 'Augmenter l\'engagement',
        details: `Moyenne d'événements par session faible (${userFlows.averageEventsPerFlow})`,
        expectedImpact: 'Augmentation de la rétention',
      });
    }

    return recommendations;
  }
}

module.exports = new BehaviorAnalysisService();
