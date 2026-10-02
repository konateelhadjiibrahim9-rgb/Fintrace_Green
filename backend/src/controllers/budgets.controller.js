const budgetService = require('../services/budget.service');

class BudgetsController {
  async create(req, res, next) {
    try {
      const budget = await budgetService.createBudget({
        ...req.body,
        userId: req.user.uid,
        idempotencyKey: req.get('Idempotency-Key') || req.body?.idempotencyKey,
      });
      res.status(201).json({ success: true, data: budget });
    } catch (error) { next(error); }
  }

  async update(req, res, next) {
    try {
      const budget = await budgetService.updateBudget({
        ...req.body,
        id: req.params.id,
        userId: req.user.uid,
        idempotencyKey: req.get('Idempotency-Key') || req.body?.idempotencyKey,
      });
      res.json({ success: true, data: budget });
    } catch (error) { next(error); }
  }

  async remove(req, res, next) {
    try {
      const result = await budgetService.deleteBudget({
        id: req.params.id,
        userId: req.user.uid,
        idempotencyKey: req.get('Idempotency-Key') || req.body?.idempotencyKey,
      });
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }
}

module.exports = new BudgetsController();
