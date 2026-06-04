/**
 * User Tracking Routes - Routes API pour l'analyse comportementale
 * 
 * Préfixes: /api/tracking
 * 
 * Routes publiques (authentification optionnelle pour les events depuis le frontend):
 * - POST /tracking/event - Enregistrer un événement
 * - POST /tracking/session - Créer/mettre à jour une session
 * 
 * Routes protégées (admin uniquement):
 * - GET /tracking/realtime - Métriques en temps réel
 * - GET /tracking/dashboard - Tableau de bord comportemental
 * - GET /tracking/report - Rapport complet
 * - GET /tracking/funnel - Analyse de funnel
 * - GET /tracking/heatmap - Heatmap des clics
 * - GET /tracking/pain-points - Points de friction
 * - GET /tracking/action-analysis - Analyse des actions
 * - GET /tracking/user-flows - Flux utilisateurs
 */

const express = require('express');
const router = express.Router();
const userTrackingController = require('../controllers/userTracking.controller');
const { authenticateUser, requireAdmin } = require('../middleware/auth');

/**
 * ============================================
 * ROUTES PUBLIQUES (Collecte d'événements)
 * Authentification facultative pour permettre
 * le tracking depuis le frontend mobile
 * ============================================
 */

// Enregistrer un événement (clic, navigation, etc.)
router.post('/event', userTrackingController.trackEvent);

// Enregistrer une action avec son résultat
router.post('/action', userTrackingController.trackAction);

// Gérer les sessions utilisateurs
router.post('/session', userTrackingController.trackSession);

/**
 * ============================================
 * ROUTES PROTÉGÉES (Admin uniquement)
 * ============================================
 */

// Middleware d'authentification pour les routes suivantes
router.use(authenticateUser, requireAdmin);

// Tableau de bord comportemental (vue d'ensemble)
router.get('/dashboard', userTrackingController.getBehaviorDashboard);

// Métriques en temps réel
router.get('/realtime', userTrackingController.getRealtimeMetrics);

// Rapport comportemental complet
router.get('/report', userTrackingController.getBehaviorReport);

// Analyse de funnel de conversion
router.post('/funnel', userTrackingController.analyzeFunnel);

// Analyse des heatmaps (zones cliquées)
router.get('/heatmap', userTrackingController.analyzeHeatmap);

// Points de friction identifiés
router.get('/pain-points', userTrackingController.getPainPoints);

// Analyse détaillée des actions (succès/échecs)
router.get('/action-analysis', userTrackingController.getActionAnalysis);

// Analyse des flux utilisateurs
router.get('/user-flows', userTrackingController.getUserFlows);

module.exports = router;
