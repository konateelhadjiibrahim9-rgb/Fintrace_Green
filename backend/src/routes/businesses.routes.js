const express = require('express');
const controller = require('../controllers/businesses.controller');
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
router.get('/:businessId', controller.get);

module.exports = router;
