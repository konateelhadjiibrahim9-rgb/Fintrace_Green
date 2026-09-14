const paymentService = require('../services/payment.service');

class PaymentController {
  getMethods(req, res) {
    res.json({ success: true, data: paymentService.getMethods() });
  }

  createIntent(req, res, next) {
    try {
      const methodId = String(req.body?.methodId || '');
      paymentService.createPaymentIntent({ userId: req.user.uid, methodId });
      res.status(201).json({ success: true, data: null });
    } catch (error) {
      next(error);
    }
  }

  async getTransactions(req, res, next) {
    try {
      const transactions = await paymentService.getUserTransactions(req.user.uid);
      res.json({ success: true, data: transactions });
    } catch (error) {
      next(error);
    }
  }
}

module.exports = new PaymentController();
