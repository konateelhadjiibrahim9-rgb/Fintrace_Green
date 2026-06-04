/**
 * User Tracking Controller - Endpoints API pour l'analyse comportementale
 * 
 * Endpoints:
 * - POST /tracking/event - Enregistrer un événement
 * - POST /tracking/action - Enregistrer une action avec résultat
 * - POST /tracking/session - Créer/mettre à jour une session
 * - GET /tracking/realtime - Métriques en temps réel
 * - GET /tracking/report - Rapport comportemental complet
 * - GET /tracking/funnel - Analyse de funnel
 * - GET /tracking/heatmap - Analyse des zones cliquées
 * - GET /tracking/pain-points - Points de friction identifiés
 * - GET /tracking/action-analysis - Analyse des actions (succès/échecs)
 * - GET /tracking/user-flows - Flux utilisateurs
 */

const userTrackingService = require('../services/userTracking.service');
const logger = require('../utils/logger');

class UserTrackingController {
  /**
   * Enregistre un événement utilisateur
   */
  async trackEvent(req, res) {
    try {
      const eventData = {
        userId: req.user?.uid || req.body.userId,
        sessionId: req.body.sessionId,
        eventType: req.body.eventType,
        eventName: req.body.eventName,
        page: req.body.page,
        component: req.body.component,
        metadata: req.body.metadata || {},
        timestamp: req.body.timestamp || new Date().toISOString(),
      };

      // Validation
      if (!eventData.eventType) {
        return res.status(400).json({
          success: false,
          error: 'eventType est requis',
        });
      }

      const result = await userTrackingService.trackEvent(eventData);

      if (!result) {
        return res.status(500).json({
          success: false,
          error: 'Erreur lors de l\'enregistrement de l\'événement',
        });
      }

      res.json({
        success: true,
        data: { eventId: result.id },
      });
    } catch (error) {
      logger.error('❌ Error in trackEvent:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Enregistre une action avec son résultat
   */
  async trackAction(req, res) {
    try {
      const actionData = {
        userId: req.user?.uid || req.body.userId,
        sessionId: req.body.sessionId,
        actionType: req.body.actionType,
        actionName: req.body.actionName,
        status: req.body.status, // 'started', 'success', 'failure', 'cancelled'
        page: req.body.page,
        duration: req.body.duration,
        errorCode: req.body.errorCode,
        errorMessage: req.body.errorMessage,
        metadata: req.body.metadata || {},
      };

      // Validation
      if (!actionData.actionType || !actionData.status) {
        return res.status(400).json({
          success: false,
          error: 'actionType et status sont requis',
        });
      }

      const result = await userTrackingService.trackAction(actionData);

      if (!result) {
        return res.status(500).json({
          success: false,
          error: 'Erreur lors de l\'enregistrement de l\'action',
        });
      }

      res.json({
        success: true,
        data: { actionId: result.id },
      });
    } catch (error) {
      logger.error('❌ Error in trackAction:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Crée ou met à jour une session utilisateur
   */
  async trackSession(req, res) {
    try {
      const sessionData = {
        userId: req.user?.uid || req.body.userId,
        sessionId: req.body.sessionId,
        deviceInfo: req.body.deviceInfo || {},
        location: req.body.location || {},
        referrer: req.body.referrer,
        status: req.body.status || 'active',
      };

      if (!sessionData.userId) {
        return res.status(400).json({
          success: false,
          error: 'userId est requis',
        });
      }

      const result = await userTrackingService.trackSession(sessionData);

      if (!result) {
        return res.status(500).json({
          success: false,
          error: 'Erreur lors de l\'enregistrement de la session',
        });
      }

      res.json({
        success: true,
        data: { sessionId: result.sessionId },
      });
    } catch (error) {
      logger.error('❌ Error in trackSession:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Récupère les métriques en temps réel
   */
  async getRealtimeMetrics(req, res) {
    try {
      const metrics = await userTrackingService.getRealtimeMetrics();

      if (!metrics) {
        return res.status(500).json({
          success: false,
          error: 'Erreur lors de la récupération des métriques',
        });
      }

      res.json({
        success: true,
        data: metrics,
      });
    } catch (error) {
      logger.error('❌ Error in getRealtimeMetrics:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Génère un rapport comportemental complet
   */
  async getBehaviorReport(req, res) {
    try {
      const { startDate, endDate, userId } = req.query;

      // Dates par défaut: 7 derniers jours
      const end = endDate ? new Date(endDate).toISOString() : new Date().toISOString();
      const start = startDate 
        ? new Date(startDate).toISOString() 
        : new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

      const report = await userTrackingService.generateBehaviorReport({
        startDate: start,
        endDate: end,
        userId,
      });

      if (!report) {
        return res.status(500).json({
          success: false,
          error: 'Erreur lors de la génération du rapport',
        });
      }

      res.json({
        success: true,
        data: report,
      });
    } catch (error) {
      logger.error('❌ Error in getBehaviorReport:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Analyse de funnel de conversion
   */
  async analyzeFunnel(req, res) {
    try {
      const { steps } = req.body;

      if (!steps || !Array.isArray(steps) || steps.length < 2) {
        return res.status(400).json({
          success: false,
          error: 'steps doit être un tableau avec au moins 2 étapes',
        });
      }

      const funnelData = await userTrackingService.analyzeFunnel(steps);

      res.json({
        success: true,
        data: funnelData,
      });
    } catch (error) {
      logger.error('❌ Error in analyzeFunnel:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Analyse des heatmaps (zones cliquées)
   */
  async analyzeHeatmap(req, res) {
    try {
      const { page, startDate, endDate } = req.query;

      if (!page) {
        return res.status(400).json({
          success: false,
          error: 'page est requis',
        });
      }

      const end = endDate ? new Date(endDate).toISOString() : new Date().toISOString();
      const start = startDate 
        ? new Date(startDate).toISOString() 
        : new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

      const heatmap = await userTrackingService.analyzeHeatmap(page, { startDate: start, endDate: end });

      res.json({
        success: true,
        data: {
          page,
          period: { start, end },
          heatmap,
        },
      });
    } catch (error) {
      logger.error('❌ Error in analyzeHeatmap:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Récupère les points de friction identifiés
   */
  async getPainPoints(req, res) {
    try {
      const { startDate, endDate } = req.query;

      const end = endDate ? new Date(endDate).toISOString() : new Date().toISOString();
      const start = startDate 
        ? new Date(startDate).toISOString() 
        : new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

      // Générer le rapport pour extraire les pain points
      const report = await userTrackingService.generateBehaviorReport({
        startDate: start,
        endDate: end,
      });

      if (!report || !report.painPoints) {
        return res.status(500).json({
          success: false,
          error: 'Erreur lors de l\'analyse',
        });
      }

      res.json({
        success: true,
        data: {
          period: { start, end },
          painPoints: report.painPoints,
          recommendations: report.recommendations,
        },
      });
    } catch (error) {
      logger.error('❌ Error in getPainPoints:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Analyse détaillée des actions (succès/échecs)
   */
  async getActionAnalysis(req, res) {
    try {
      const { startDate, endDate, actionType } = req.query;

      const end = endDate ? new Date(endDate).toISOString() : new Date().toISOString();
      const start = startDate 
        ? new Date(startDate).toISOString() 
        : new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

      // Récupérer les actions
      const { getDb } = require('../config/firebase');
      const db = getDb();
      
      let query = db.collection('action_outcomes')
        .where('timestamp', '>=', start)
        .where('timestamp', '<=', end);

      if (actionType) {
        query = query.where('actionType', '==', actionType);
      }

      const snapshot = await query.get();
      const actions = snapshot.docs.map(d => d.data());

      // Analyser les données
      const actionAnalysis = userTrackingService.analyzeActions(actions);

      // Statistiques globales
      const totalActions = actions.length;
      const successCount = actions.filter(a => a.status === 'success').length;
      const failureCount = actions.filter(a => a.status === 'failure').length;

      res.json({
        success: true,
        data: {
          period: { start, end },
          summary: {
            total: totalActions,
            success: successCount,
            failure: failureCount,
            successRate: totalActions > 0 ? (successCount / totalActions * 100).toFixed(1) : 0,
          },
          actionTypes: actionAnalysis,
        },
      });
    } catch (error) {
      logger.error('❌ Error in getActionAnalysis:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Analyse des flux utilisateurs
   */
  async getUserFlows(req, res) {
    try {
      const { startDate, endDate, limit = 50 } = req.query;

      const end = endDate ? new Date(endDate).toISOString() : new Date().toISOString();
      const start = startDate 
        ? new Date(startDate).toISOString() 
        : new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

      // Récupérer les événements
      const { getDb } = require('../config/firebase');
      const db = getDb();
      
      const snapshot = await db.collection('user_events')
        .where('timestamp', '>=', start)
        .where('timestamp', '<=', end)
        .limit(parseInt(limit) * 10) // Limite augmentée pour avoir assez de données
        .get();

      const events = snapshot.docs.map(d => d.data());

      // Analyser les flux
      const userFlows = userTrackingService.analyzeUserFlows(events);

      res.json({
        success: true,
        data: {
          period: { start, end },
          flows: userFlows,
        },
      });
    } catch (error) {
      logger.error('❌ Error in getUserFlows:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }

  /**
   * Tableau de bord d'analyse comportementale
   */
  async getBehaviorDashboard(req, res) {
    try {
      const { period = '7d' } = req.query;
      
      const days = parseInt(period) || 7;
      const end = new Date().toISOString();
      const start = new Date(Date.now() - days * 24 * 60 * 60 * 1000).toISOString();

      // Exécuter plusieurs analyses en parallèle
      const [
        realtimeMetrics,
        behaviorReport,
      ] = await Promise.all([
        userTrackingService.getRealtimeMetrics(),
        userTrackingService.generateBehaviorReport({ startDate: start, endDate: end }),
      ]);

      res.json({
        success: true,
        data: {
          period: { start, end, days },
          realtime: realtimeMetrics,
          summary: behaviorReport?.summary || {},
          painPoints: behaviorReport?.painPoints || [],
          recommendations: behaviorReport?.recommendations || [],
          userFlows: behaviorReport?.userFlows || {},
        },
      });
    } catch (error) {
      logger.error('❌ Error in getBehaviorDashboard:', error.message);
      res.status(500).json({
        success: false,
        error: 'Erreur serveur',
      });
    }
  }
}

module.exports = new UserTrackingController();
