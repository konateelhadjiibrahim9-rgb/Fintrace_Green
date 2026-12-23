const express = require('express');
const controller = require('../controllers/transaction-rules.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateUser);
router.post('/:id/execution', controller.incrementExecutionCount);

module.exports = router;
