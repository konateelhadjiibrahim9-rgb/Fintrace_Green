/**
 * Routes API pour la vérification d'unicité des emails et numéros de téléphone
 */

const express = require('express');
const router = express.Router();
const uniquenessController = require('../controllers/uniqueness.controller');
const { authenticateUser } = require('../middleware/auth');

/**
 * @route   GET /api/uniqueness/check-email
 * @desc    Vérifie si un email est déjà utilisé
 * @access  Public (pour validation en temps réel lors de l'inscription)
 */
router.get('/check-email', uniquenessController.checkEmail);

/**
 * @route   GET /api/uniqueness/check-phone
 * @desc    Vérifie si un numéro de téléphone est déjà utilisé
 * @access  Public (pour validation en temps réel)
 */
router.get('/check-phone', uniquenessController.checkPhone);

/**
 * @route   POST /api/uniqueness/check-both
 * @desc    Vérifie simultanément email et téléphone
 * @access  Public (pour validation en temps réel)
 */
router.post('/check-both', uniquenessController.checkBoth);

/**
 * @route   POST /api/uniqueness/update-email
 * @desc    Met à jour l'email d'un utilisateur
 * @access  Private (authentification requise)
 */
router.post('/update-email', authenticateUser, uniquenessController.updateEmail);

/**
 * @route   POST /api/uniqueness/update-phone
 * @desc    Met à jour le numéro de téléphone d'un utilisateur
 * @access  Private (authentification requise)
 */
router.post('/update-phone', authenticateUser, uniquenessController.updatePhone);

module.exports = router;
