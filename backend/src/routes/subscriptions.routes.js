const express = require('express');
const router = express.Router();
const subscriptionsController = require('../controllers/subscriptions.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

router.use(authenticateUser, requireAdmin);

router.get('/', subscriptionsController.getAll);
router.get('/stats', subscriptionsController.getStats);
router.get('/:id', subscriptionsController.getById);
router.put('/:id', subscriptionsController.update);
router.post('/grant/:userId', subscriptionsController.grantPremium);
router.post('/revoke/:userId', subscriptionsController.revoke);

module.exports = router;
