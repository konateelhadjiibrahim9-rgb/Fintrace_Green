const express = require('express');
const router = express.Router();
const verificationController = require('../controllers/verification.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');
const { requireSelfOrAdmin } = require('../middleware/ownership');
const { authLimiter } = require('../middleware/rateLimiter');

/**
 * Routes de vérification par OTP
 * Base path: /api/verification
 */

// Envoyer un code OTP (avec rate limiting pour éviter les abus)
router.post('/send-otp', authenticateUser, authLimiter, verificationController.sendOTP);

// Vérifier un code OTP
router.post('/verify-otp', authenticateUser, authLimiter, verificationController.verifyOTP);

// Renvoyer un code OTP
router.post('/resend-otp', authenticateUser, authLimiter, verificationController.resendOTP);

// Récupérer le statut d'une session
router.get('/status/:sessionId', authenticateUser, verificationController.getStatus);

// Récupérer le statut de vérification d'un utilisateur
router.get('/user/:userId/status', authenticateUser, requireSelfOrAdmin('userId'), verificationController.getUserVerificationStatus);

// Nettoyer les sessions expirées (protégé - admin uniquement)
router.post('/cleanup', authenticateUser, requireAdmin, verificationController.cleanupSessions);

// Vérifier la configuration
router.get('/config', authenticateUser, requireAdmin, verificationController.getConfig);

module.exports = router;
