const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');

/**
 * Service pour collecter et analyser les métriques de performance
 * Stocke les données de performance dans Firestore
 */
class PerformanceMetricsService {
  /**
   * Enregistrer une métrique de performance
   */
  async trackMetric(data) {
    const db = getDb();
    const { userId, sessionId, metricName, value, unit, metadata } = data;

    const metricRef = db.collection('performance_metrics').doc();
    await metricRef.set({
      userId: userId || null,
      sessionId: sessionId || null,
      metricName,
      value: parseFloat(value),
      unit: unit || 'ms',
      metadata: metadata || {},
      timestamp: admin.firestore.Timestamp.now(),
      createdAt: admin.firestore.Timestamp.now(),
    });

    return { id: metricRef.id, success: true };
  }

  /**
   * Analyser les temps de chargement
   */
  async analyzeLoadTimes(startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    const snapshot = await db.collection('performance_metrics')
      .where('metricName', '==', 'page_load_time')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const metrics = snapshot.docs.map(doc => doc.data());
    
    if (metrics.length === 0) {
      return { average: 0, slowestPages: [], byPage: {} };
    }

    // Calculer les temps moyens par page
    const byPage = {};
    metrics.forEach(metric => {
      const page = metric.metadata?.page || 'unknown';
      if (!byPage[page]) {
        byPage[page] = { total: 0, count: 0 };
      }
      byPage[page].total += metric.value;
      byPage[page].count += 1;
    });

    // Calculer les moyennes
    const average = metrics.reduce((sum, m) => sum + m.value, 0) / metrics.length;
    const pageAverages = Object.entries(byPage).map(([page, data]) => ({
      page,
      average: data.total / data.count,
      count: data.count,
    }));

    // Identifier les pages les plus lentes
    const slowestPages = pageAverages
      .sort((a, b) => b.average - a.average)
      .slice(0, 10);

    return {
      average: Math.round(average),
      slowestPages,
      byPage: Object.fromEntries(
        pageAverages.map(p => [p.page, Math.round(p.average)])
      ),
    };
  }

  /**
   * Analyser les taux de succès par action
   */
  async analyzeSuccessRates(startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    const snapshot = await db.collection('action_outcomes')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const actions = snapshot.docs.map(doc => doc.data());
    
    if (actions.length === 0) {
      return {};
    }

    // Grouper par type d'action
    const byAction = {};
    actions.forEach(action => {
      const type = action.actionType || 'unknown';
      if (!byAction[type]) {
        byAction[type] = { success: 0, failure: 0, total: 0 };
      }
      byAction[type].total += 1;
      if (action.status === 'success') {
        byAction[type].success += 1;
      } else {
        byAction[type].failure += 1;
      }
    });

    // Calculer les taux
    const successRates = {};
    Object.entries(byAction).forEach(([type, data]) => {
      successRates[type] = {
        total: data.total,
        success: data.success,
        failure: data.failure,
        successRate: data.total > 0 ? Math.round((data.success / data.total) * 100) : 0,
        failureRate: data.total > 0 ? Math.round((data.failure / data.total) * 100) : 0,
      };
    });

    return successRates;
  }

  /**
   * Analyser les erreurs
   */
  async analyzeErrors(startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    const snapshot = await db.collection('user_events')
      .where('eventType', '==', 'error')
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const errors = snapshot.docs.map(doc => doc.data());
    
    if (errors.length === 0) {
      return { total: 0, byType: {}, mostFrequent: [] };
    }

    // Grouper par type d'erreur
    const byType = {};
    errors.forEach(error => {
      const type = error.properties?.errorType || 'unknown';
      if (!byType[type]) {
        byType[type] = { count: 0, messages: [] };
      }
      byType[type].count += 1;
      byType[type].messages.push(error.properties?.errorMessage || 'No message');
    });

    // Identifier les erreurs les plus fréquentes
    const mostFrequent = Object.entries(byType)
      .map(([type, data]) => ({ type, count: data.count }))
      .sort((a, b) => b.count - a.count)
      .slice(0, 10);

    return {
      total: errors.length,
      byType: Object.fromEntries(
        Object.entries(byType).map(([type, data]) => [type, data.count])
      ),
      mostFrequent,
    };
  }

  /**
   * Obtenir les métriques de performance par utilisateur
   */
  async getUserPerformanceMetrics(userId, startDate, endDate) {
    const db = getDb();
    const startTimestamp = new Date(startDate);
    const endTimestamp = new Date(endDate);

    const snapshot = await db.collection('performance_metrics')
      .where('userId', '==', userId)
      .where('timestamp', '>=', startTimestamp)
      .where('timestamp', '<=', endTimestamp)
      .get();

    const metrics = snapshot.docs.map(doc => doc.data());
    
    if (metrics.length === 0) {
      return { total: 0, byMetric: {} };
    }

    // Grouper par type de métrique
    const byMetric = {};
    metrics.forEach(metric => {
      const name = metric.metricName;
      if (!byMetric[name]) {
        byMetric[name] = { total: 0, count: 0, values: [] };
      }
      byMetric[name].total += metric.value;
      byMetric[name].count += 1;
      byMetric[name].values.push(metric.value);
    });

    // Calculer les statistiques
    const stats = {};
    Object.entries(byMetric).forEach(([name, data]) => {
      const values = data.values.sort((a, b) => a - b);
      stats[name] = {
        average: Math.round(data.total / data.count),
        min: values[0],
        max: values[values.length - 1],
        median: values[Math.floor(values.length / 2)],
        count: data.count,
      };
    });

    return {
      total: metrics.length,
      byMetric: stats,
    };
  }
}

module.exports = new PerformanceMetricsService();
