const express = require('express');
const router = express.Router();
const subscriptionsController = require('../controllers/subscriptions.controller');
const {
  authenticateUser,
  requireAdmin,
  requireSuperAdmin,
} = require('../middleware/auth');

router.get('/me', authenticateUser, (req, res, next) => {
  subscriptionsController.getCurrentForUser(req, res, next);
});
router.post('/me/cancel', authenticateUser, (req, res, next) => {
  subscriptionsController.cancelCurrentForUser(req, res, next);
});

router.use(authenticateUser, requireAdmin);

router.get('/', subscriptionsController.getAll);
router.get('/stats', subscriptionsController.getStats);
router.get('/:id', subscriptionsController.getById);
router.put('/:id', subscriptionsController.update);
router.post('/grant/:userId', requireSuperAdmin, subscriptionsController.grantPremium);
router.post('/revoke/:userId', subscriptionsController.revoke);

module.exports = router;
