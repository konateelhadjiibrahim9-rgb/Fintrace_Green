const express = require('express');
const controller = require('../controllers/recurring-transactions.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateUser);
router.post('/', controller.create);
router.put('/:id', controller.update);
router.delete('/:id', controller.remove);
router.post('/:id/execution', controller.markExecuted);

module.exports = router;
