const aiService = require('../services/ai.service');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

function getAuthenticatedUid(req) {
  if (!req.user?.uid) throw new AppError('Authentification requise.', 401, 'AUTH_REQUIRED');
  return req.user.uid;
}

class AIController {
  /** Financial records are loaded server-side; client body is deliberately ignored. */
  async analyzeBudget(req, res, next) {
    try {
      const userId = getAuthenticatedUid(req);
      const analysis = await aiService.analyzeBudgetForUser(userId);
      logger.info('AI budget analysis generated', { userId });
      res.json({ success: true, data: analysis });
    } catch (error) {
      next(error);
    }
  }

  async analyzeESG(req, res, next) {
    try {
      const userId = getAuthenticatedUid(req);
      const analysis = await aiService.analyzeESGForUser(userId);
      logger.info('AI ESG analysis generated', { userId });
      res.json({ success: true, data: analysis });
    } catch (error) {
      next(error);
    }
  }

  async analyzeReceipt(req, res, next) {
    try {
      getAuthenticatedUid(req);
      if (!req.file) throw new AppError('Aucune image fournie.', 400, 'INVALID_RECEIPT');
      const analysis = await aiService.analyzeReceipt(req.file.buffer, req.file.mimetype);
      res.json({ success: true, data: analysis });
    } catch (error) {
      next(error);
    }
  }
}

module.exports = new AIController();
