const express = require('express');
const completeVerificationController = require('../controllers/complete-verification.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();

/**
 * Routes de vérification complète
 * Gère la validation email, téléphone et image de profil
 */

// Récupérer le statut de vérification complet
// GET /api/verification/:userId/complete-status
router.get('/:userId/complete-status', completeVerificationController.getCompleteVerificationStatus);

// Upload et validation de l'image de profil
// POST /api/verification/:userId/profile-picture
router.post('/:userId/profile-picture', completeVerificationController.uploadProfilePicture);

// Envoi OTP pour vérification
// POST /api/verification/:userId/send-complete-otp
router.post('/:userId/send-complete-otp', completeVerificationController.sendCompleteOTP);

// Vérification complète (email + téléphone)
// POST /api/verification/:userId/verify-complete
router.post('/:userId/verify-complete', completeVerificationController.verifyComplete);

// Ignorer une étape de vérification (photo de profil uniquement)
// POST /api/verification/:userId/skip/:step
router.post('/:userId/skip/:step', completeVerificationController.skipVerificationStep);

module.exports = router;
