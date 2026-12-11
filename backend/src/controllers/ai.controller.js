const aiService = require('../services/ai.service');
const logger = require('../utils/logger');

/**
 * Contrôleur pour les endpoints d'analyse IA
 */
class AIController {
  /**
   * Analyse ESG des transactions
   */
  async analyzeESG(req, res, next) {
    try {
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
      next(error);
    }
  }

  /**
   * Analyse budgétaire
   */
  async analyzeBudget(req, res, next) {
    try {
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
      next(error);
    }
  }

  /**
   * Analyse de reçu/facture (multimodal)
   */
  async analyzeReceipt(req, res, next) {
    try {
      logger.info('Demande analyse reçu reçue', {
        userId: req.user?.uid,
        fileSize: req.file.size,
      });

      const analysis = await aiService.analyzeReceipt(req.file.buffer, req.file.detectedMime);

      res.json({
        success: true,
        data: analysis,
      });
    } catch (error) {
      logger.error('Erreur contrôleur analyse reçu:', error.message);
      next(error);
    }
  }
}

module.exports = new AIController();
