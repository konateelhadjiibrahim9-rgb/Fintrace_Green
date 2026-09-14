const express = require('express');
const router = express.Router();
const analyticsController = require('../controllers/analytics.controller');
const { authMiddleware, adminMiddleware } = require('../middleware/auth');

// Les métriques agrégées révèlent des informations commerciales et ne sont
// accessibles qu'aux administrateurs authentifiés.
router.use(authMiddleware, adminMiddleware);

// Dashboard analytics principal - Utilise le vrai contrôleur
router.get('/dashboard', (req, res, next) => {
  analyticsController.getDashboard(req, res, next);
});

// User growth analytics
router.get('/user-growth', (req, res, next) => {
  analyticsController.getUserGrowth(req, res, next);
});

// Revenue analytics
router.get('/revenue', (req, res, next) => {
  analyticsController.getRevenue(req, res, next);
});

router.get('/timeseries', (req, res, next) => {
  analyticsController.getTimeSeries(req, res, next);
});

// System health
router.get('/system-health', (req, res, next) => {
  analyticsController.getSystemHealth(req, res, next);
});

// Placeholder routes pour les autres endpoints (à implémenter)
router.get('/esg', (req, res) => res.json({ success: true, data: { message: 'ESG analytics - à implémenter' } }));
router.get('/transactions', (req, res) => res.json({ success: true, data: { message: 'Transaction analytics - à implémenter' } }));
router.get('/recommendations', (req, res) => res.json({ success: true, data: { message: 'Recommendation analytics - à implémenter' } }));

// Rapports personnalisés (admin uniquement)
router.post('/reports/custom', adminMiddleware, (req, res) => {
  res.json({ success: true, data: { message: 'Custom reports - à implémenter' } });
});

module.exports = router;
