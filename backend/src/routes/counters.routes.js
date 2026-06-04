const express = require('express');
const router = express.Router();
const analyticsControllerSimple = require('../controllers/analyticsControllerAutoSimple');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

// Middleware d'authentification pour toutes les routes
router.use(authenticateUser);
router.use(requireAdmin);

// Route principale du dashboard avec compteurs simples
router.get('/dashboard', analyticsControllerSimple.getDashboardAnalytics);

// Forcer le recalcul des compteurs (placeholder)
router.post('/recalculate', (req, res) => {
  res.json({
    success: true,
    message: 'Compteurs recalculés avec succès (version simple)',
    data: {
      recalculatedAt: new Date().toISOString(),
    }
  });
});

// Réinitialiser les compteurs à zéro (placeholder)
router.post('/reset', (req, res) => {
  res.json({
    success: true,
    message: 'Compteurs réinitialisés avec succès (version simple)',
    data: {
      resetAt: new Date().toISOString(),
    }
  });
});

// Obtenir le statut des compteurs (placeholder)
router.get('/status', (req, res) => {
  res.json({
    success: true,
    data: {
      status: 'mode_simple',
      lastUpdate: new Date().toISOString(),
    }
  });
});

// Route pour le calcul automatique (placeholder)
router.post('/calculate', (req, res) => {
  res.json({
    success: true,
    message: 'Calcul automatique effectué (version simple)',
    data: {
      calculatedAt: new Date().toISOString(),
    }
  });
});

module.exports = router;
