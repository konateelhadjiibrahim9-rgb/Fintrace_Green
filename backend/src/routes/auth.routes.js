const express = require('express');
const router = express.Router();
const authController = require('../controllers/auth.controller');
const { authenticateUser } = require('../middleware/auth');
const { authLimiter } = require('../middleware/rateLimiter');

router.post('/register', authLimiter, authController.register);
// Firebase Admin SDK ne valide pas les mots de passe. Les clients utilisent
// Firebase Auth directement puis présentent un ID token à /me. Ces anciens
// endpoints sont conservés avec un 410 pour éviter toute régression vers une
// authentification qui délivrerait un JWT sans validation de mot de passe.
router.post('/login', authLimiter, (req, res) => {
  res.status(410).json({
    success: false,
    error: 'AUTH_FLOW_RETIRED',
    message: 'Utilisez Firebase Auth côté client puis /api/auth/me.',
  });
});
router.post('/admin/login', authLimiter, (req, res) => {
  res.status(410).json({
    success: false,
    error: 'AUTH_FLOW_RETIRED',
    message: 'Utilisez Firebase Auth côté client puis /api/auth/me.',
  });
});
router.get('/me', authenticateUser, authController.getProfile);
router.post('/logout', authenticateUser, authController.logout);

module.exports = router;
