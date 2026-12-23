const express = require('express');
const notificationsController = require('../controllers/notifications.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();

// Firestore notification documents are created only by this authenticated,
// server-mediated path. Ownership and server fields are derived server-side.
router.post('/', authenticateUser, notificationsController.createNotification);

module.exports = router;
