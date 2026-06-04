const express = require('express');
const router = express.Router();
const adminController = require('../controllers/admin.controller');
const { authenticateUser, requireAdmin, requireSuperAdmin } = require('../middleware/auth');

// All admin routes require authentication + admin role
router.use(authenticateUser, requireAdmin);

router.get('/', adminController.listAdmins);
router.post('/', requireSuperAdmin, adminController.createAdmin);
router.put('/:id', requireSuperAdmin, adminController.updateAdmin);
router.delete('/:id', requireSuperAdmin, adminController.deleteAdmin);
router.get('/audit-logs', adminController.getAuditLogs);
router.put('/change-password', adminController.changePassword);

module.exports = router;
