/**
 * Routes API pour la gestion des sessions utilisateurs
 */

const express = require('express');
const router = express.Router();
const sessionController = require('../controllers/session.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

/**
 * @route   POST /api/sessions/create
 * @desc    Crée une nouvelle session
 * @access  Private (authentification requise)
 */
router.post('/create', authenticateUser, sessionController.createSession);

/**
 * @route   GET /api/sessions/user/:userId
 * @desc    Récupère toutes les sessions d'un utilisateur
 * @access  Private (authentification requise, utilisateur ou admin)
 */
router.get('/user/:userId', authenticateUser, sessionController.getUserSessions);

/**
 * @route   PUT /api/sessions/:sessionId/activity
 * @desc    Met à jour l'activité d'une session
 * @access  Private (authentification requise)
 */
router.put('/:sessionId/activity', authenticateUser, sessionController.updateSessionActivity);

/**
 * @route   POST /api/sessions/:sessionId/invalidate
 * @desc    Invalide une session spécifique
 * @access  Private (authentification requise)
 */
router.post('/:sessionId/invalidate', authenticateUser, sessionController.invalidateSession);

/**
 * @route   POST /api/sessions/user/:userId/invalidate-all
 * @desc    Invalide toutes les sessions d'un utilisateur
 * @access  Private (authentification requise, utilisateur ou admin)
 */
router.post('/user/:userId/invalidate-all', authenticateUser, sessionController.invalidateAllUserSessions);

/**
 * @route   POST /api/sessions/user/:userId/invalidate-others
 * @desc    Invalide toutes les sessions sauf l'actuelle
 * @access  Private (authentification requise)
 */
router.post('/user/:userId/invalidate-others', authenticateUser, sessionController.invalidateOtherSessions);

/**
 * @route   GET /api/sessions/:sessionId/validate
 * @desc    Vérifie si une session est valide
 * @access  Private (authentification requise)
 */
router.get('/:sessionId/validate', authenticateUser, sessionController.validateSession);

/**
 * @route   POST /api/sessions/cleanup
 * @desc    Nettoie les sessions expirées
 * @access  Private (admin uniquement)
 */
router.post('/cleanup', requireAdmin, sessionController.cleanupExpiredSessions);

/**
 * @route   GET /api/sessions/user/:userId/stats
 * @desc    Récupère les statistiques de sessions d'un utilisateur
 * @access  Private (authentification requise)
 */
router.get('/user/:userId/stats', authenticateUser, sessionController.getSessionStats);

/**
 * @route   POST /api/sessions/user/:userId/mark-deleted
 * @desc    Marque un compte comme supprimé et invalide toutes les sessions
 * @access  Private (admin uniquement)
 */
router.post('/user/:userId/mark-deleted', requireAdmin, sessionController.markAccountAsDeleted);

module.exports = router;
