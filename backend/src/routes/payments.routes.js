const express = require('express');
const paymentController = require('../controllers/payment.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateUser);
router.get('/methods', (req, res) => paymentController.getMethods(req, res));
router.post('/intents', (req, res, next) => paymentController.createIntent(req, res, next));
router.get('/transactions', (req, res, next) => paymentController.getTransactions(req, res, next));

module.exports = router;
