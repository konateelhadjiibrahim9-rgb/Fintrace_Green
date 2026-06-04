/**
 * User Tracking Service - Module d'analyse avancée des interactions utilisateurs
 * 
 * Fonctionnalités:
 * - Collecte d'événements (clics, navigation, actions)
 * - Analyse des comportements en temps réel
 * - Suivi des succès/échecs des actions
 * - Génération de rapports détaillés
 * - Heatmaps et funnel analytics
 */

const { getDb } = require('../config/firebase');
const logger = require('../utils/logger');

class UserTrackingService {
  constructor() {
    this._db = null;
    this.EVENT_BATCH_SIZE = 100;
    this.SESSION_TIMEOUT = 30 * 60 * 1000; // 30 minutes
  }

  /**
   * Getter lazy pour la connexion Firestore
   * Initialise la connexion uniquement quand nécessaire
   */
  get db() {
    if (!this._db) {
      this._db = getDb();
    }
    return this._db;
  }

  /**
   * ============================================
   * COLLECTE D'ÉVÉNEMENTS
   * ============================================
   */

  /**
   * Enregistre un événement utilisateur
   * @param {Object} event - Données de l'événement
   */
  async trackEvent(event) {
    const {
      userId,
      sessionId,
      eventType,        // 'click', 'navigation', 'action', 'error', 'scroll', 'input'
      eventName,        // Nom spécifique de l'événement
      page,             // Page/écran actuel
      component,        // Composant concerné
      metadata = {},    // Données additionnelles
      timestamp = new Date().toISOString(),
    } = event;

    if (!userId || !eventType) {
      logger.warn('❌ Event tracking missing required fields:', { userId, eventType });
      return null;
    }

    const eventData = {
      userId,
      sessionId: sessionId || this.generateSessionId(userId),
      eventType,
      eventName,
      page,
      component,
      metadata,
      timestamp,
      createdAt: new Date().toISOString(),
    };

    try {
      const docRef = await this.db.collection('user_events').add(eventData);
      
      // Mettre à jour les métriques en temps réel
      await this.updateRealtimeMetrics(eventData);
      
      logger.debug(`📊 Event tracked: ${eventType} - ${eventName} (User: ${userId})`);
      return { id: docRef.id, ...eventData };
    } catch (error) {
      logger.error('❌ Error tracking event:', error.message);
      return null;
    }
  }

  /**
   * Enregistre une action avec son résultat (succès/échec)
   * @param {Object} action - Données de l'action
   */
  async trackAction(action) {
    const {
      userId,
      sessionId,
      actionType,       // 'create_transaction', 'add_account', 'login', 'payment', etc.
      actionName,
      status,           // 'started', 'success', 'failure', 'cancelled'
      page,
      duration,         // Durée de l'action en ms
      errorCode,        // Code d'erreur si échec
      errorMessage,     // Message d'erreur si échec
      metadata = {},
    } = action;

    const actionData = {
      userId,
      sessionId,
      actionType,
      actionName,
      status,
      page,
      duration,
      errorCode,
      errorMessage,
      metadata,
      timestamp: new Date().toISOString(),
      createdAt: new Date().toISOString(),
    };

    try {
      const docRef = await this.db.collection('action_outcomes').add(actionData);
      
      // Mettre à jour les statistiques d'action
      await this.updateActionStats(actionData);
      
      logger.debug(`🎯 Action tracked: ${actionType} - ${status} (User: ${userId})`);
      return { id: docRef.id, ...actionData };
    } catch (error) {
      logger.error('❌ Error tracking action:', error.message);
      return null;
    }
  }

  /**
   * Crée ou met à jour une session utilisateur
   * @param {Object} session - Données de la session
   */
  async trackSession(session) {
    const {
      userId,
      sessionId,
      deviceInfo = {},
      location = {},
      referrer,
      status = 'active', // 'active', 'ended', 'timeout'
    } = session;

    const sessionData = {
      userId,
      sessionId: sessionId || this.generateSessionId(userId),
      deviceInfo: {
        userAgent: deviceInfo.userAgent,
        platform: deviceInfo.platform,
        screenResolution: deviceInfo.screenResolution,
        language: deviceInfo.language,
        ...deviceInfo,
      },
      location,
      referrer,
      status,
      startTime: new Date().toISOString(),
      lastActivity: new Date().toISOString(),
      endTime: status === 'ended' ? new Date().toISOString() : null,
      pageViews: 0,
      events: 0,
      actions: 0,
    };

    try {
      const sessionRef = this.db.collection('user_sessions').doc(sessionData.sessionId);
      await sessionRef.set(sessionData, { merge: true });
      
      return sessionData;
    } catch (error) {
      logger.error('❌ Error tracking session:', error.message);
      return null;
    }
  }

  /**
   * ============================================
   * ANALYSE EN TEMPS RÉEL
   * ============================================
   */

  /**
   * Met à jour les métriques en temps réel
   */
  async updateRealtimeMetrics(event) {
    const date = new Date().toISOString().split('T')[0];
    const hour = new Date().getHours();
    const metricRef = this.db.collection('analytics_realtime').doc(`${date}_${hour}`);

    const update = {
      date,
      hour,
      lastUpdated: new Date().toISOString(),
    };

    // Incrémenter les compteurs
    update[`events.${event.eventType}`] = this.db.FieldValue?.increment(1) || 1;
    update[`pages.${event.page}`] = this.db.FieldValue?.increment(1) || 1;
    update.totalEvents = this.db.FieldValue?.increment(1) || 1;

    try {
      await metricRef.set(update, { merge: true });
    } catch (error) {
      logger.debug('Realtime metrics update skipped:', error.message);
    }
  }

  /**
   * Met à jour les statistiques d'action
   */
  async updateActionStats(action) {
    const date = new Date().toISOString().split('T')[0];
    const statsRef = this.db.collection('action_stats').doc(`${action.actionType}_${date}`);

    const update = {
      actionType: action.actionType,
      date,
      lastUpdated: new Date().toISOString(),
    };

    update[`status.${action.status}`] = this.db.FieldValue?.increment(1) || 1;
    update.total = this.db.FieldValue?.increment(1) || 1;

    if (action.duration) {
      update.totalDuration = this.db.FieldValue?.increment(action.duration) || action.duration;
    }

    try {
      await statsRef.set(update, { merge: true });
    } catch (error) {
      logger.debug('Action stats update skipped:', error.message);
    }
  }

  /**
   * ============================================
   * RAPPORTS ET ANALYSES
   * ============================================
   */

  /**
   * Génère un rapport complet d'analyse comportementale
   */
  async generateBehaviorReport({ startDate, endDate, userId = null }) {
    const report = {
      period: { startDate, endDate },
      summary: {},
      userFlows: [],
      actionAnalysis: [],
      painPoints: [],
      recommendations: [],
    };

    try {
      // Construire la requête de base
      let eventsQuery = this.db.collection('user_events')
        .where('timestamp', '>=', startDate)
        .where('timestamp', '<=', endDate);
      
      let actionsQuery = this.db.collection('action_outcomes')
        .where('timestamp', '>=', startDate)
        .where('timestamp', '<=', endDate);

      if (userId) {
        eventsQuery = eventsQuery.where('userId', '==', userId);
        actionsQuery = actionsQuery.where('userId', '==', userId);
      }

      // Récupérer les données
      const [eventsSnap, actionsSnap] = await Promise.all([
        eventsQuery.get(),
        actionsQuery.get(),
      ]);

      const events = eventsSnap.docs.map(d => d.data());
      const actions = actionsSnap.docs.map(d => d.data());

      // Analyser les données
      report.summary = this.analyzeSummary(events, actions);
      report.userFlows = this.analyzeUserFlows(events);
      report.actionAnalysis = this.analyzeActions(actions);
      report.painPoints = this.identifyPainPoints(events, actions);
      report.recommendations = this.generateRecommendations(report.painPoints, report.userFlows);

      return report;
    } catch (error) {
      logger.error('❌ Error generating behavior report:', error.message);
      return null;
    }
  }

  /**
   * Analyse le funnel de conversion
   */
  async analyzeFunnel(steps) {
    const funnelData = [];
    
    for (let i = 0; i < steps.length; i++) {
      const step = steps[i];
      const count = await this.countEvents(step.eventType, step.eventName, step.timeRange);
      
      funnelData.push({
        step: i + 1,
        name: step.name,
        eventType: step.eventType,
        count,
        conversionRate: i > 0 ? (count / funnelData[i - 1].count * 100).toFixed(1) : 100,
        dropOffRate: i > 0 ? ((funnelData[i - 1].count - count) / funnelData[i - 1].count * 100).toFixed(1) : 0,
      });
    }

    return funnelData;
  }

  /**
   * Analyse les heatmaps (zones les plus cliquées)
   */
  async analyzeHeatmap(page, { startDate, endDate }) {
    const query = this.db.collection('user_events')
      .where('eventType', '==', 'click')
      .where('page', '==', page)
      .where('timestamp', '>=', startDate)
      .where('timestamp', '<=', endDate);

    const snapshot = await query.get();
    const clicks = snapshot.docs.map(d => d.data());

    // Agréger par composant/zone
    const heatmap = {};
    clicks.forEach(click => {
      const key = click.component || 'unknown';
      if (!heatmap[key]) {
        heatmap[key] = { clicks: 0, users: new Set() };
      }
      heatmap[key].clicks++;
      heatmap[key].users.add(click.userId);
    });

    // Convertir en tableau trié
    return Object.entries(heatmap)
      .map(([component, data]) => ({
        component,
        clicks: data.clicks,
        uniqueUsers: data.users.size,
        intensity: Math.min(100, (data.clicks / clicks.length * 100).toFixed(1)),
      }))
      .sort((a, b) => b.clicks - a.clicks);
  }

  /**
   * Récupère les métriques en temps réel
   */
  async getRealtimeMetrics() {
    const now = new Date();
    const date = now.toISOString().split('T')[0];
    const hour = now.getHours();

    try {
      logger.info('[getRealtimeMetrics] Starting...');
      
      // Utilisateurs actifs (sessions des dernières 5 minutes)
      const fiveMinutesAgo = new Date(now.getTime() - 5 * 60 * 1000).toISOString();
      logger.info(`[getRealtimeMetrics] fiveMinutesAgo: ${fiveMinutesAgo}`);
      
      logger.info('[getRealtimeMetrics] Querying user_sessions...');
      const activeSessionsSnap = await this.db.collection('user_sessions')
        .where('lastActivity', '>=', fiveMinutesAgo)
        .where('status', '==', 'active')
        .get();
      logger.info(`[getRealtimeMetrics] user_sessions result: ${activeSessionsSnap.size} docs`);

      // Événements des dernières 5 minutes
      logger.info('[getRealtimeMetrics] Querying user_events...');
      const recentEventsSnap = await this.db.collection('user_events')
        .where('timestamp', '>=', fiveMinutesAgo)
        .get();
      logger.info(`[getRealtimeMetrics] user_events result: ${recentEventsSnap.size} docs`);

      // Actions récentes
      logger.info('[getRealtimeMetrics] Querying action_outcomes...');
      const recentActionsSnap = await this.db.collection('action_outcomes')
        .where('timestamp', '>=', fiveMinutesAgo)
        .get();
      logger.info(`[getRealtimeMetrics] action_outcomes result: ${recentActionsSnap.size} docs`);

      return {
        timestamp: now.toISOString(),
        activeUsers: activeSessionsSnap.size,
        activeSessions: activeSessionsSnap.docs.map(d => ({
          userId: d.data().userId,
          sessionId: d.id,
          pageViews: d.data().pageViews,
          lastActivity: d.data().lastActivity,
        })),
        recentEvents: {
          total: recentEventsSnap.size,
          byType: this.groupBy(recentEventsSnap.docs.map(d => d.data()), 'eventType'),
        },
        recentActions: {
          total: recentActionsSnap.size,
          byStatus: this.groupBy(recentActionsSnap.docs.map(d => d.data()), 'status'),
        },
      };
    } catch (error) {
      logger.error('❌ Error getting realtime metrics:');
      logger.error('Error object:', error);
      logger.error('Error string:', String(error));
      if (error instanceof Error) {
        logger.error('Error message:', error.message);
        logger.error('Error stack:', error.stack);
      }
      return null;
    }
  }

  /**
   * ============================================
   * MÉTHODES UTILITAIRES D'ANALYSE
   * ============================================
   */

  analyzeSummary(events, actions) {
    const uniqueUsers = new Set(events.map(e => e.userId));
    const uniqueSessions = new Set(events.map(e => e.sessionId));
    
    return {
      totalEvents: events.length,
      totalActions: actions.length,
      uniqueUsers: uniqueUsers.size,
      uniqueSessions: uniqueSessions.size,
      eventsPerUser: events.length / uniqueUsers.size || 0,
      eventsByType: this.groupBy(events, 'eventType'),
      topPages: this.getTopItems(events, 'page', 10),
      topComponents: this.getTopItems(events.filter(e => e.component), 'component', 10),
    };
  }

  analyzeUserFlows(events) {
    // Grouper par session
    const sessions = this.groupBy(events, 'sessionId');
    
    const flows = Object.entries(sessions).map(([sessionId, sessionEvents]) => {
      const sorted = sessionEvents.sort((a, b) => new Date(a.timestamp) - new Date(b.timestamp));
      const pages = sorted.map(e => e.page).filter(Boolean);
      const uniquePages = [...new Set(pages)];
      
      return {
        sessionId,
        userId: sorted[0]?.userId,
        entryPage: pages[0],
        exitPage: pages[pages.length - 1],
        pageSequence: uniquePages,
        duration: sorted.length > 1 
          ? new Date(sorted[sorted.length - 1].timestamp) - new Date(sorted[0].timestamp)
          : 0,
        eventsCount: sorted.length,
      };
    });

    // Identifier les chemins les plus communs
    const pathCounts = {};
    flows.forEach(flow => {
      const path = flow.pageSequence.join(' → ');
      pathCounts[path] = (pathCounts[path] || 0) + 1;
    });

    const commonPaths = Object.entries(pathCounts)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([path, count]) => ({ path, count, percentage: (count / flows.length * 100).toFixed(1) }));

    return {
      totalFlows: flows.length,
      averageEventsPerFlow: events.length / flows.length || 0,
      commonPaths,
      bounceRate: (flows.filter(f => f.eventsCount <= 1).length / flows.length * 100).toFixed(1),
    };
  }

  analyzeActions(actions) {
    const grouped = this.groupBy(actions, 'actionType');
    
    return Object.entries(grouped).map(([actionType, actionList]) => {
      const byStatus = this.groupBy(actionList, 'status');
      const successCount = byStatus.success?.length || 0;
      const failureCount = byStatus.failure?.length || 0;
      const total = actionList.length;
      
      const avgDuration = actionList
        .filter(a => a.duration && a.status === 'success')
        .reduce((sum, a) => sum + a.duration, 0) / successCount || 0;

      // Erreurs les plus communes
      const errors = actionList
        .filter(a => a.errorCode)
        .reduce((acc, a) => {
          acc[a.errorCode] = (acc[a.errorCode] || 0) + 1;
          return acc;
        }, {});

      return {
        actionType,
        total,
        success: { count: successCount, rate: (successCount / total * 100).toFixed(1) },
        failure: { count: failureCount, rate: (failureCount / total * 100).toFixed(1) },
        started: byStatus.started?.length || 0,
        cancelled: byStatus.cancelled?.length || 0,
        averageSuccessDuration: Math.round(avgDuration),
        commonErrors: Object.entries(errors)
          .sort((a, b) => b[1] - a[1])
          .slice(0, 3)
          .map(([code, count]) => ({ code, count })),
      };
    }).sort((a, b) => b.total - a.total);
  }

  identifyPainPoints(events, actions) {
    const painPoints = [];

    // 1. Actions avec taux d'échec élevé
    const actionAnalysis = this.analyzeActions(actions);
    actionAnalysis
      .filter(a => parseFloat(a.failure.rate) > 20)
      .forEach(a => {
        painPoints.push({
          type: 'high_failure_rate',
          severity: parseFloat(a.failure.rate) > 50 ? 'high' : 'medium',
          action: a.actionType,
          failureRate: a.failure.rate,
          description: `${a.failure.count} échecs sur ${a.total} tentatives`,
          recommendation: `Analyser les erreurs: ${a.commonErrors.map(e => e.code).join(', ')}`,
        });
      });

    // 2. Pages avec beaucoup d'erreurs
    const errorEvents = events.filter(e => e.eventType === 'error');
    const errorsByPage = this.groupBy(errorEvents, 'page');
    Object.entries(errorsByPage)
      .sort((a, b) => b[1].length - a[1].length)
      .slice(0, 3)
      .forEach(([page, errors]) => {
        painPoints.push({
          type: 'error_prone_page',
          severity: errors.length > 10 ? 'high' : 'medium',
          page,
          errorCount: errors.length,
          description: `${errors.length} erreurs sur la page ${page}`,
          recommendation: 'Vérifier les erreurs JavaScript et la stabilité de la page',
        });
      });

    // 3. Composants peu utilisés (potentiellement mal placés)
    const clickEvents = events.filter(e => e.eventType === 'click');
    const componentUsage = this.groupBy(clickEvents, 'component');
    // Logique pour identifier les composants sous-utilisés...

    return painPoints.sort((a, b) => {
      const severityOrder = { high: 3, medium: 2, low: 1 };
      return severityOrder[b.severity] - severityOrder[a.severity];
    });
  }

  generateRecommendations(painPoints, userFlows) {
    const recommendations = [];

    // Basé sur les pain points
    painPoints.forEach(point => {
      switch (point.type) {
        case 'high_failure_rate':
          recommendations.push({
            priority: point.severity,
            category: 'UX',
            action: `Simplifier le flux "${point.action}"`,
            expectedImpact: 'Réduction des échecs de 30%',
            details: point.recommendation,
          });
          break;
        case 'error_prone_page':
          recommendations.push({
            priority: point.severity,
            category: 'Technical',
            action: `Stabiliser la page "${point.page}"`,
            expectedImpact: 'Réduction des erreurs de 50%',
            details: point.recommendation,
          });
          break;
      }
    });

    // Basé sur les user flows
    if (parseFloat(userFlows.bounceRate) > 40) {
      recommendations.push({
        priority: 'high',
        category: 'Engagement',
        action: 'Améliorer l\'onboarding initial',
        expectedImpact: `Réduction du bounce rate de ${userFlows.bounceRate}% à 25%`,
        details: 'Les utilisateurs quittent après peu d\'interactions',
      });
    }

    return recommendations;
  }

  /**
   * ============================================
   * MÉTHODES UTILITAIRES
   * ============================================
   */

  async countEvents(eventType, eventName, timeRange) {
    let query = this.db.collection('user_events')
      .where('eventType', '==', eventType);

    if (eventName) {
      query = query.where('eventName', '==', eventName);
    }

    if (timeRange) {
      query = query
        .where('timestamp', '>=', timeRange.start)
        .where('timestamp', '<=', timeRange.end);
    }

    const snapshot = await query.count().get();
    return snapshot.data().count;
  }

  groupBy(array, key) {
    return array.reduce((result, item) => {
      const groupKey = item[key] || 'unknown';
      if (!result[groupKey]) {
        result[groupKey] = [];
      }
      result[groupKey].push(item);
      return result;
    }, {});
  }

  getTopItems(array, key, limit = 10) {
    const counts = {};
    array.forEach(item => {
      const val = item[key];
      if (val) {
        counts[val] = (counts[val] || 0) + 1;
      }
    });

    return Object.entries(counts)
      .sort((a, b) => b[1] - a[1])
      .slice(0, limit)
      .map(([name, count]) => ({ name, count, percentage: (count / array.length * 100).toFixed(1) }));
  }

  generateSessionId(userId) {
    return `${userId}_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
  }
}

module.exports = new UserTrackingService();
