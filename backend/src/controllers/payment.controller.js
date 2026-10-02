const paymentService = require('../services/payment.service');

class PaymentController {
  getMethods(req, res) {
    res.json({ success: true, data: paymentService.getMethods() });
  }

  async getUserMethods(req, res, next) {
    try {
      const methods = await paymentService.getUserPaymentMethods(req.user.uid);
      res.json({ success: true, data: methods });
    } catch (error) {
      next(error);
    }
  }

  async createUserMethod(req, res, next) {
    try {
      const method = await paymentService.createUserPaymentMethod(req.user.uid, req.body);
      res.status(201).json({ success: true, data: method });
    } catch (error) {
      next(error);
    }
  }

  async updateUserMethod(req, res, next) {
    try {
      const method = await paymentService.updateUserPaymentMethod(
        req.user.uid,
        req.params.methodId,
        req.body,
      );
      res.json({ success: true, data: method });
    } catch (error) {
      next(error);
    }
  }

  async deactivateUserMethod(req, res, next) {
    try {
      const method = await paymentService.deactivateUserPaymentMethod(
        req.user.uid,
        req.params.methodId,
      );
      res.json({ success: true, data: method });
    } catch (error) {
      next(error);
    }
  }

  async setDefaultUserMethod(req, res, next) {
    try {
      const method = await paymentService.setDefaultUserPaymentMethod(
        req.user.uid,
        req.params.methodId,
      );
      res.json({ success: true, data: method });
    } catch (error) {
      next(error);
    }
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
