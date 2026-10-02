const express = require('express');
const paymentController = require('../controllers/payment.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateUser);
router.get('/methods', (req, res) => paymentController.getMethods(req, res));
router.get('/methods/user', (req, res, next) => paymentController.getUserMethods(req, res, next));
router.post('/methods/user', (req, res, next) => paymentController.createUserMethod(req, res, next));
router.put('/methods/user/:methodId', (req, res, next) => paymentController.updateUserMethod(req, res, next));
router.delete('/methods/user/:methodId', (req, res, next) => paymentController.deactivateUserMethod(req, res, next));
router.post('/methods/user/:methodId/default', (req, res, next) => paymentController.setDefaultUserMethod(req, res, next));
router.post('/intents', (req, res, next) => paymentController.createIntent(req, res, next));
router.get('/transactions', (req, res, next) => paymentController.getTransactions(req, res, next));

module.exports = router;
