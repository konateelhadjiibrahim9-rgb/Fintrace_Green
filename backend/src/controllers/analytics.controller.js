const analyticsService = require('../services/analytics.service');

class AnalyticsController {
  async getDashboard(req, res, next) {
    try {
      const stats = await analyticsService.getDashboardStats();
      res.json({ success: true, data: stats });
    } catch (error) { next(error); }
  }

  async getUserGrowth(req, res, next) {
    try {
      const data = await analyticsService.getUserGrowth(req.query);
      res.json({ success: true, data });
    } catch (error) { next(error); }
  }

  async getRevenue(req, res, next) {
    try {
      const data = await analyticsService.getRevenueReport(req.query);
      res.json({ success: true, data });
    } catch (error) { next(error); }
  }

  async getTimeSeries(req, res, next) {
    try {
      const data = await analyticsService.getTimeSeries(req.query);
      res.json({ success: true, data });
    } catch (error) { next(error); }
  }

  async getSystemHealth(req, res, next) {
    try {
      const health = await analyticsService.getSystemHealth();
      res.json({ success: true, data: health });
    } catch (error) { next(error); }
  }
}

module.exports = new AnalyticsController();
