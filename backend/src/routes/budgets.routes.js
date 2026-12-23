const express = require('express');
const budgetsController = require('../controllers/budgets.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateUser);
router.post('/', budgetsController.create);
router.put('/:id', budgetsController.update);
router.delete('/:id', budgetsController.remove);

module.exports = router;
