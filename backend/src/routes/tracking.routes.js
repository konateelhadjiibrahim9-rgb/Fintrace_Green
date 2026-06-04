const express = require('express');
const router = express.Router();
const userTrackingService = require('../services/userTracking.service');
const { authMiddleware, requireAdmin } = require('../middleware/auth');

/**
 * Routes pour le module de tracking type PostHog
 * Ces endpoints nécessitent une authentification admin
 */

/**
 * @route   POST /api/tracking/event
 * @desc    Enregistre un événement utilisateur
 * @access  Public (pour le client Flutter)
 */
router.post('/event', async (req, res, next) => {
  try {
    const result = await userTrackingService.trackEvent(req.body);
    res.status(201).json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/tracking/action
 * @desc    Enregistre une action avec son résultat
 * @access  Public (pour le client Flutter)
 */
router.post('/action', async (req, res, next) => {
  try {
    const result = await userTrackingService.trackAction(req.body);
    res.status(201).json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/tracking/session
 * @desc    Crée ou met à jour une session utilisateur
 * @access  Public (pour le client Flutter)
 */
router.post('/session', async (req, res, next) => {
  try {
    const result = await userTrackingService.trackSession(req.body);
    res.status(201).json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/dashboard
 * @desc    Récupère les métriques du dashboard temps réel
 * @access  Admin
 */
router.get('/dashboard', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const metrics = await userTrackingService.getRealtimeMetrics();
    res.json(metrics);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/realtime
 * @desc    Récupère les données en temps réel (alias pour dashboard)
 * @access  Admin
 */
router.get('/realtime', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const metrics = await userTrackingService.getRealtimeMetrics();
    res.json(metrics);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/tracking/report
 * @desc    Génère un rapport complet d'analyse comportementale
 * @access  Admin
 */
router.post('/report', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate, userId } = req.body;
    const report = await userTrackingService.generateBehaviorReport({ startDate, endDate, userId });
    res.json(report);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/tracking/funnel
 * @desc    Analyse un funnel de conversion
 * @access  Admin
 */
router.post('/funnel', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { steps } = req.body;
    const funnel = await userTrackingService.analyzeFunnel(steps);
    res.json(funnel);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/heatmap
 * @desc    Analyse les heatmaps d'une page
 * @access  Admin
 */
router.get('/heatmap', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { page, startDate, endDate } = req.query;
    const heatmap = await userTrackingService.analyzeHeatmap(page, { startDate, endDate });
    res.json(heatmap);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/user-flows
 * @desc    Analyse les parcours utilisateurs
 * @access  Admin
 */
router.get('/user-flows', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const report = await userTrackingService.generateBehaviorReport({ startDate, endDate });
    res.json(report.userFlows);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/pain-points
 * @desc    Identifie les points de douleur
 * @access  Admin
 */
router.get('/pain-points', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const report = await userTrackingService.generateBehaviorReport({ startDate, endDate });
    res.json(report.painPoints);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/action-analysis
 * @desc    Analyse les actions utilisateurs
 * @access  Admin
 */
router.get('/action-analysis', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const report = await userTrackingService.generateBehaviorReport({ startDate, endDate });
    res.json(report.actionAnalysis);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/tracking/recommendations
 * @desc    Génère des recommandations d'amélioration
 * @access  Admin
 */
router.get('/recommendations', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const report = await userTrackingService.generateBehaviorReport({ startDate, endDate });
    res.json(report.recommendations);
  } catch (error) {
    next(error);
  }
});

module.exports = router;
