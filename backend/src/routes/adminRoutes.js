const express = require('express');
const router = express.Router();
const adminController = require('../controllers/adminController');
const { authMiddleware, adminMiddleware } = require('../middleware/auth');

// Middleware d'authentification et d'autorisation admin
router.use(authMiddleware);
router.use(adminMiddleware);

// Dashboard principal
router.get('/dashboard', adminController.getDashboard);

// Gestion des utilisateurs
router.get('/users', adminController.getUsers);
router.get('/users/:userId', adminController.getUserDetails);
router.post('/users/:userId/suspend', adminController.suspendUser);

// Analytics ESG
router.get('/analytics/esg', adminController.getESGAnalytics);

// Gestion des recommandations
router.get('/recommendations', adminController.getRecommendations);

// Configuration système
router.get('/config', adminController.getSystemConfig);
router.put('/config/:configId', adminController.updateSystemConfig);

// Actions administrateur
router.post('/notifications/send', adminController.sendNotification);

module.exports = router;
