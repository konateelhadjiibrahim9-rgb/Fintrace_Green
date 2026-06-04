const express = require('express');
const router = express.Router();
const performanceMetricsService = require('../services/performanceMetrics.service');
const { authMiddleware, requireAdmin } = require('../middleware/auth');

/**
 * Routes pour les métriques de performance
 * Ces endpoints permettent de collecter et analyser les données de performance
 */

/**
 * @route   POST /api/performance/metric
 * @desc    Enregistre une métrique de performance
 * @access  Public (pour le client Flutter)
 */
router.post('/metric', async (req, res, next) => {
  try {
    const result = await performanceMetricsService.trackMetric(req.body);
    res.status(201).json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/performance/load-times
 * @desc    Analyse les temps de chargement
 * @access  Admin
 */
router.get('/load-times', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const analysis = await performanceMetricsService.analyzeLoadTimes(startDate, endDate);
    res.json(analysis);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/performance/success-rates
 * @desc    Analyse les taux de succès par action
 * @access  Admin
 */
router.get('/success-rates', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const analysis = await performanceMetricsService.analyzeSuccessRates(startDate, endDate);
    res.json(analysis);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/performance/errors
 * @desc    Analyse les erreurs
 * @access  Admin
 */
router.get('/errors', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const analysis = await performanceMetricsService.analyzeErrors(startDate, endDate);
    res.json(analysis);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/performance/user/:userId
 * @desc    Obtenir les métriques de performance par utilisateur
 * @access  Admin
 */
router.get('/user/:userId', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { userId } = req.params;
    const { startDate, endDate } = req.query;
    const metrics = await performanceMetricsService.getUserPerformanceMetrics(userId, startDate, endDate);
    res.json(metrics);
  } catch (error) {
    next(error);
  }
});

module.exports = router;
