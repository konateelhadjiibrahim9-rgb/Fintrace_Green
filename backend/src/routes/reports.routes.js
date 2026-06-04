const express = require('express');
const router = express.Router();
const reportGenerationService = require('../services/reportGeneration.service');
const { authMiddleware, requireAdmin } = require('../middleware/auth');

/**
 * Routes pour la génération de rapports techniques et marketing
 * Ces endpoints permettent de générer des rapports exploitables
 */

/**
 * @route   GET /api/reports/technical
 * @desc    Génère un rapport technique
 * @access  Admin
 */
router.get('/technical', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const report = await reportGenerationService.generateTechnicalReport(startDate, endDate);
    res.json(report);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/reports/marketing
 * @desc    Génère un rapport marketing
 * @access  Admin
 */
router.get('/marketing', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { startDate, endDate } = req.query;
    const report = await reportGenerationService.generateMarketingReport(startDate, endDate);
    res.json(report);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/reports/custom
 * @desc    Génère un rapport personnalisé
 * @access  Admin
 */
router.post('/custom', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const report = await reportGenerationService.generateCustomReport(req.body);
    res.json(report);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/reports/export/csv
 * @desc    Exporte un rapport en CSV
 * @access  Admin
 */
router.post('/export/csv', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { report } = req.body;
    const csv = await reportGenerationService.exportToCSV(report);
    res.setHeader('Content-Type', 'text/csv');
    res.setHeader('Content-Disposition', 'attachment; filename=report.csv');
    res.send(csv);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/reports/export/json
 * @desc    Exporte un rapport en JSON
 * @access  Admin
 */
router.post('/export/json', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { report } = req.body;
    const json = await reportGenerationService.exportToJSON(report);
    res.setHeader('Content-Type', 'application/json');
    res.setHeader('Content-Disposition', 'attachment; filename=report.json');
    res.send(json);
  } catch (error) {
    next(error);
  }
});

module.exports = router;
