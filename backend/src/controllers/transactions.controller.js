const transactionService = require('../services/transaction.service');

class TransactionsController {
  async getAll(req, res, next) {
    try {
      const result = await transactionService.getAllTransactions(req.query);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getById(req, res, next) {
    try {
      const tx = await transactionService.getTransactionById(req.params.userId, req.params.id);
      res.json({ success: true, data: tx });
    } catch (error) { next(error); }
  }

  async getStats(req, res, next) {
    try {
      const stats = await transactionService.getTransactionStats(req.query);
      res.json({ success: true, data: stats });
    } catch (error) { next(error); }
  }

  async create(req, res, next) {
    try {
      // Une transaction utilisateur ne peut jamais être créée pour un autre UID.
      const transaction = await transactionService.createTransaction({
        ...req.body,
        userId: req.user.uid,
      });
      res.status(201).json({ success: true, data: transaction });
    } catch (error) { 
      next(error); 
    }
  }
}

module.exports = new TransactionsController();
