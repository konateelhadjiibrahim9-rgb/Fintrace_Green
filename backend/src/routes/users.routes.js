const express = require('express');
const router = express.Router();
const usersController = require('../controllers/users.controller');
const {
  authenticateUser,
  requireAdmin,
  requireSuperAdminForUserPrivileges,
  requireSuperAdminForPrivilegedCreate,
} = require('../middleware/auth');

// Route pour mettre à jour le FCM token (accessible aux utilisateurs authentifiés)
router.post('/fcm-token', authenticateUser, usersController.updateFCMToken);

// Routes admin (requièrent authentification et droits admin)
router.use(authenticateUser, requireAdmin);

router.post('/', requireSuperAdminForPrivilegedCreate, usersController.create);
router.get('/', usersController.getAll);
router.get('/:id', usersController.getById);
router.put('/:id', requireSuperAdminForUserPrivileges, usersController.update);
router.delete('/:id', usersController.remove);
router.get('/:id/activity', usersController.getActivity);

module.exports = router;
