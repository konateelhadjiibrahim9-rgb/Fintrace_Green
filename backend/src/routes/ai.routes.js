const express = require('express');
const router = express.Router();
const aiController = require('../controllers/ai.controller');
const { authenticateUser } = require('../middleware/auth');
const { requirePremium } = require('../middleware/premiumAuthorization');
const multer = require('multer');

// Configuration de multer pour l'upload d'images
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 5 * 1024 * 1024, // 5MB max
  },
  fileFilter: (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new Error('Seuls les fichiers image sont acceptés'), false);
    }
  },
});

/**
 * Routes pour l'analyse IA
 * @route POST /api/ai/esg - Analyse ESG des transactions
 * @route POST /api/ai/budget - Analyse budgétaire
 * @route POST /api/ai/receipt - Analyse de reçu/facture
 */

// Analyse ESG
router.post(
  '/esg',
  authenticateUser,
  requirePremium,
  aiController.validateESGAnalysis(),
  aiController.analyzeESG
);

// Analyse budgétaire
router.post(
  '/budget',
  authenticateUser,
  requirePremium,
  aiController.validateBudgetAnalysis(),
  aiController.analyzeBudget
);

// Analyse de reçu/facture
router.post(
  '/receipt',
  authenticateUser,
  upload.single('image'),
  aiController.analyzeReceipt
);

module.exports = router;
