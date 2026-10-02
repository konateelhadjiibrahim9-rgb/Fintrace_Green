const express = require('express');
const router = express.Router();
const transactionsController = require('../controllers/transactions.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

router.use(authenticateUser);

router.get('/', requireAdmin, transactionsController.getAll);
router.post('/', transactionsController.create);
router.post('/sync', transactionsController.sync);
router.post('/migrate-account-id', transactionsController.migrateAccountId);
router.get('/stats', requireAdmin, transactionsController.getStats);
router.put('/:id', transactionsController.update);
router.delete('/:id', transactionsController.remove);
router.get('/:userId/:id', requireAdmin, transactionsController.getById);

module.exports = router;
