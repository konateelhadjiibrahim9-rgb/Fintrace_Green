const express = require('express');
const router = express.Router();
const accountService = require('../services/account.service');
const accountsController = require('../controllers/accounts.controller');
const { authMiddleware, requireAdmin } = require('../middleware/auth');

// Self-service mutations are backend-only. Admin routes below remain scoped
// to administrators and are intentionally separate from the user contract.
router.post('/me', authMiddleware, accountsController.createCurrentUserAccount);
router.post('/me/reset', authMiddleware, accountsController.resetCurrentUserFinancialData);
router.put('/me/:accountId', authMiddleware, accountsController.updateCurrentUserAccount);
router.delete('/me/:accountId', authMiddleware, accountsController.deleteCurrentUserAccount);

/**
 * Routes pour la gestion des comptes bancaires et Mobile Money
 */

/**
 * @route   GET /api/accounts
 * @desc    Récupère tous les comptes (avec pagination)
 * @access  Admin
 * @query   sortBy: accountType, createdAt, currency, isDefault, type ou updatedAt (défaut createdAt)
 * @query   order: asc|desc (défaut desc); page >= 1 (défaut 1); limit >= 1 (défaut 20, plafond 100)
 * @query   Paramètre invalide: HTTP 400
 */
router.get('/', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { page, limit, userId, type, sortBy, order } = req.query;
    const result = await accountService.getAllAccounts({ page, limit, userId, type, sortBy, order });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/accounts/user/:userId
 * @desc    Récupère les comptes d'un utilisateur spécifique
 * @access  Admin
 * @query   Mêmes paramètres de tri et pagination que GET /api/accounts.
 */
router.get('/user/:userId', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const { page, limit, type, sortBy, order } = req.query;
    const result = await accountService.getAllAccounts({ 
      page, 
      limit, 
      userId: req.params.userId, 
      type, 
      sortBy, 
      order 
    });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/accounts/:userId/:accountId
 * @desc    Récupère un compte spécifique
 * @access  Admin
 */
router.get('/:userId/:accountId', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const account = await accountService.getAccountById(req.params.userId, req.params.accountId);
    res.json(account);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   POST /api/accounts
 * @desc    Crée un nouveau compte
 * @access  Admin
 */
router.post('/', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const account = await accountService.createAccount(req.body);
    res.status(201).json(account);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   PUT /api/accounts/:userId/:accountId
 * @desc    Met à jour un compte
 * @access  Admin
 */
router.put('/:userId/:accountId', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const account = await accountService.updateAccount(req.params.userId, req.params.accountId, req.body);
    res.json(account);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   DELETE /api/accounts/:userId/:accountId
 * @desc    Supprime un compte
 * @access  Admin
 */
router.delete('/:userId/:accountId', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const result = await accountService.deleteAccount(req.params.userId, req.params.accountId);
    res.json(result);
  } catch (error) {
    next(error);
  }
});

/**
 * @route   GET /api/accounts/:userId/stats
 * @desc    Récupère les statistiques des comptes d'un utilisateur
 * @access  Admin
 */
router.get('/:userId/stats', authMiddleware, requireAdmin, async (req, res, next) => {
  try {
    const stats = await accountService.getAccountStats(req.params.userId);
    res.json(stats);
  } catch (error) {
    next(error);
  }
});

module.exports = router;
