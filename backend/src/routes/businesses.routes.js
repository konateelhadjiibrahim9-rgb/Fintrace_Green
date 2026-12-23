const express = require('express');
const controller = require('../controllers/businesses.controller');
const ledgerController = require('../controllers/business-ledger.controller');
const obligationsController = require('../controllers/business-obligations.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

const router = express.Router();
router.get('/admin', authenticateUser, requireAdmin, controller.listAllForAdmin);
router.use(authenticateUser);
router.get('/', controller.listMine);
router.post('/', controller.create);
router.get('/:businessId/members', controller.listMembers);
router.post('/:businessId/members', controller.addMember);
router.patch('/:businessId/members/:memberUid', controller.updateMember);
router.delete('/:businessId/members/:memberUid', controller.removeMember);
router.get('/:businessId/cashboxes', ledgerController.listCashboxes);
router.post('/:businessId/cashboxes', ledgerController.createCashbox);
router.get('/:businessId/cashboxes/:cashboxId/summary', ledgerController.cashboxSummary);
router.patch('/:businessId/cashboxes/:cashboxId', ledgerController.updateCashbox);
router.get('/:businessId/journal-entries', ledgerController.listJournalEntries);
router.get('/:businessId/cashflow-comparison', ledgerController.cashComparison);
router.post('/:businessId/journal-entries', ledgerController.createJournalEntry);
router.get('/:businessId/obligations/:kind', obligationsController.list);
router.post('/:businessId/obligations/:kind', obligationsController.create);
router.get('/:businessId/obligations/:kind/:documentId', obligationsController.get);
router.post('/:businessId/obligations/:kind/:documentId/settlements', obligationsController.settle);
router.get('/:businessId', controller.get);

module.exports = router;
