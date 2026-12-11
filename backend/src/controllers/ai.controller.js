const aiService = require('../services/ai.service');
const logger = require('../utils/logger');
const { body, validationResult } = require('express-validator');

/**
 * Contrôleur pour les endpoints d'analyse IA
 */
class AIController {
  /**
   * Analyse ESG des transactions
   */
  async analyzeESG(req, res) {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
      }

      const { transactions, userProfile } = req.body;

      logger.info('Demande analyse ESG reçue', {
        userId: req.user?.uid,
        transactionCount: transactions?.length,
      });

      const analysis = await aiService.analyzeESG(transactions, userProfile);

      res.json({
        success: true,
        data: analysis,
      });
    } catch (error) {
      logger.error('Erreur contrôleur analyse ESG:', error.message);
      res.status(500).json({
        success: false,
        error: error.message,
      });
    }
  }

  /**
   * Analyse budgétaire
   */
  async analyzeBudget(req, res) {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
      }

      const { transactions, budget } = req.body;

      logger.info('Demande analyse budgétaire reçue', {
        userId: req.user?.uid,
        transactionCount: transactions?.length,
      });

      const analysis = await aiService.analyzeBudget(transactions, budget);

      res.json({
        success: true,
        data: analysis,
      });
    } catch (error) {
      logger.error('Erreur contrôleur analyse budgétaire:', error.message);
      res.status(500).json({
        success: false,
        error: error.message,
      });
    }
  }

  /**
   * Analyse de reçu/facture (multimodal)
   */
  async analyzeReceipt(req, res) {
    try {
      if (!req.file) {
        return res.status(400).json({
          success: false,
          error: 'Aucune image fournie',
        });
      }

      logger.info('Demande analyse reçu reçue', {
        userId: req.user?.uid,
        fileSize: req.file.size,
      });

      const analysis = await aiService.analyzeReceipt(req.file.buffer);

      res.json({
        success: true,
        data: analysis,
      });
    } catch (error) {
      logger.error('Erreur contrôleur analyse reçu:', error.message);
      res.status(500).json({
        success: false,
        error: error.message,
      });
    }
  }

  /**
   * Validation middleware pour analyse ESG
   */
  validateESGAnalysis() {
    return [
      body('transactions').isArray().withMessage('Transactions doit être un tableau'),
      body('userProfile').isObject().withMessage('UserProfile doit être un objet'),
    ];
  }

  /**
   * Validation middleware pour analyse budgétaire
   */
  validateBudgetAnalysis() {
    return [
      body('transactions').isArray().withMessage('Transactions doit être un tableau'),
      body('budget').isObject().withMessage('Budget doit être un objet'),
      body('budget.period').isObject().withMessage('La période du budget est obligatoire'),
      body('budget.period.year')
        .isInt({ min: 2000, max: 2100 })
        .withMessage('L’année du budget doit être comprise entre 2000 et 2100'),
      body('budget.period.month')
        .isInt({ min: 1, max: 12 })
        .withMessage('Le mois du budget doit être compris entre 1 et 12'),
    ];
  }
}

module.exports = new AIController();
