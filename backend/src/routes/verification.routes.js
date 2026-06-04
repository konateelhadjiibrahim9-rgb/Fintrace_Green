const express = require('express');
const router = express.Router();
const verificationController = require('../controllers/verification.controller');
const { authenticateUser } = require('../middleware/auth');
const { authLimiter } = require('../middleware/rateLimiter');

/**
 * Routes de vérification par OTP
 * Base path: /api/verification
 */

// Envoyer un code OTP (avec rate limiting pour éviter les abus)
router.post('/send-otp', authLimiter, verificationController.sendOTP);

// Vérifier un code OTP
router.post('/verify-otp', authLimiter, verificationController.verifyOTP);

// Renvoyer un code OTP
router.post('/resend-otp', authLimiter, verificationController.resendOTP);

// Récupérer le statut d'une session
router.get('/status/:sessionId', verificationController.getStatus);

// Récupérer le statut de vérification d'un utilisateur
router.get('/user/:userId/status', verificationController.getUserVerificationStatus);

// Nettoyer les sessions expirées (protégé - admin uniquement)
router.post('/cleanup', authenticateUser, verificationController.cleanupSessions);

// Vérifier la configuration
router.get('/config', verificationController.getConfig);

module.exports = router;
