const subscriptionService = require('../services/subscription.service');

class SubscriptionsController {
  async getCurrentForUser(req, res, next) {
    try {
      const subscription = await subscriptionService.getCurrentSubscriptionForUser(req.user.uid);
      res.json({ success: true, data: subscription });
    } catch (error) { next(error); }
  }

  async cancelCurrentForUser(req, res, next) {
    try {
      const result = await subscriptionService.cancelCurrentSubscriptionForUser(req.user.uid);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getAll(req, res, next) {
    try {
      const result = await subscriptionService.getAllSubscriptions(req.query);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getById(req, res, next) {
    try {
      const sub = await subscriptionService.getSubscriptionById(req.params.id);
      res.json({ success: true, data: sub });
    } catch (error) { next(error); }
  }

  async update(req, res, next) {
    try {
      const sub = await subscriptionService.updateSubscription(req.params.id, req.body);
      res.json({ success: true, data: sub });
    } catch (error) { next(error); }
  }

  async grantPremium(req, res, next) {
    try {
      const { userId } = req.params;
      const { tier, durationDays } = req.body;
      const sub = await subscriptionService.grantPremium(userId, {
        tier,
        durationDays,
        grantedBy: req.user.uid,
      });
      res.status(201).json({ success: true, data: sub });
    } catch (error) { next(error); }
  }

  async revoke(req, res, next) {
    try {
      const result = await subscriptionService.revokeSubscription(req.params.userId);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getStats(req, res, next) {
    try {
      const stats = await subscriptionService.getSubscriptionStats();
      res.json({ success: true, data: stats });
    } catch (error) { next(error); }
  }
}

module.exports = new SubscriptionsController();
