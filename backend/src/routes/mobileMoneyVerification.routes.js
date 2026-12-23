/**
 * Routes API pour la vérification OTP des comptes Mobile Money
 */

const express = require('express');
const router = express.Router();
const mobileMoneyVerificationController = require('../controllers/mobileMoneyVerification.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

/**
 * @route   POST /api/mobile-money-verification/send-otp
 * @desc    Envoie un code OTP pour vérifier l'ajout d'un compte Mobile Money
 * @access  Private (authentification requise)
 */
router.post('/send-otp', authenticateUser, mobileMoneyVerificationController.sendOTP);

/**
 * @route   POST /api/mobile-money-verification/verify-otp
 * @desc    Vérifie le code OTP saisi
 * @access  Private (authentification requise)
 */
router.post('/verify-otp', authenticateUser, mobileMoneyVerificationController.verifyOTP);

/**
 * @route   POST /api/mobile-money-verification/resend-otp
 * @desc    Renvoie un nouveau code OTP
 * @access  Private (authentification requise)
 */
router.post('/resend-otp', authenticateUser, mobileMoneyVerificationController.resendOTP);

/**
 * @route   GET /api/mobile-money-verification/status/:sessionId
 * @desc    Récupère le statut d'une session de vérification
 * @access  Private (authentification requise)
 */
router.get('/status/:sessionId', authenticateUser, mobileMoneyVerificationController.getStatus);

/**
 * @route   POST /api/mobile-money-verification/cleanup
 * @desc    Nettoie les sessions expirées (admin uniquement)
 * @access  Private (admin uniquement)
 */
router.post('/cleanup', authenticateUser, requireAdmin, mobileMoneyVerificationController.cleanup);

module.exports = router;
