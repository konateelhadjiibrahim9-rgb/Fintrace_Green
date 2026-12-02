const express = require('express');
const router = express.Router();
const esgController = require('../controllers/esgController');
const { authMiddleware } = require('../middleware/auth');
const { requireSelfOrAdmin } = require('../middleware/ownership');

// Middleware d'authentification
router.use(authMiddleware);

// SÉCURITÉ: chaque route ciblant un :userId est limitée à son propriétaire (ou un admin)
router.param('userId', (req, res, next) => requireSelfOrAdmin('userId')(req, res, next));

// Calculer l'empreinte carbone
router.post('/users/:userId/carbon-footprint', esgController.calculateCarbonFootprint);

// Calculer le score ESG
router.post('/users/:userId/esg-score', esgController.calculateESGScore);

// Générer des recommandations ESG
router.post('/users/:userId/recommendations', esgController.generateRecommendations);

// Obtenir les tendances ESG
router.get('/users/:userId/trends', esgController.getESGTrends);

module.exports = router;
