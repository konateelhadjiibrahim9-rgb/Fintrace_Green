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
      console.log('🔍 TransactionsController.create a reçu req.body:', JSON.stringify(req.body, null, 2));
      console.log('🔍 Content-Type:', req.get('Content-Type'));
      
      const transaction = await transactionService.createTransaction(req.body);
      res.status(201).json({ success: true, data: transaction });
    } catch (error) { 
      console.error('❌ Erreur TransactionsController.create:', error);
      next(error); 
    }
  }
}

module.exports = new TransactionsController();
