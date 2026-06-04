const express = require('express');
const router = express.Router();
const transactionsController = require('../controllers/transactions.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

router.use(authenticateUser);

router.get('/', requireAdmin, transactionsController.getAll);
router.post('/', transactionsController.create);
router.get('/stats', requireAdmin, transactionsController.getStats);
router.get('/:userId/:id', requireAdmin, transactionsController.getById);

module.exports = router;
