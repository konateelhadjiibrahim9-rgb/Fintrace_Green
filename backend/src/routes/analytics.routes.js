const express = require('express');
const router = express.Router();
const analyticsController = require('../controllers/analytics.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

router.use(authenticateUser, requireAdmin);

router.get('/dashboard', analyticsController.getDashboard);
router.get('/user-growth', analyticsController.getUserGrowth);
router.get('/revenue', analyticsController.getRevenue);
router.get('/system-health', analyticsController.getSystemHealth);

module.exports = router;
