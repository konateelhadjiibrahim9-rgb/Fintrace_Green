/**
 * Contrôleur pour la gestion des sessions utilisateurs
 */

const SessionService = require('../services/session.service');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

let sessionService = null;

function getSessionService() {
  if (!sessionService) {
    sessionService = new SessionService();
  }
  return sessionService;
}

function requireUserAccess(req, requestedUserId, { allowAdmin = true } = {}) {
  const authenticatedUserId = req.user?.uid;
  if (!authenticatedUserId) {
    throw new AppError('Utilisateur authentifié requis', 401, 'AUTH_REQUIRED');
  }

  const isAdmin = allowAdmin && req.user?.isAdmin === true;
  if (requestedUserId && requestedUserId !== authenticatedUserId && !isAdmin) {
    throw new AppError('Accès interdit à cet utilisateur', 403, 'FORBIDDEN');
  }

  return requestedUserId && isAdmin ? requestedUserId : authenticatedUserId;
}

class SessionController {
  /**
   * POST /api/sessions/create
   * Crée une nouvelle session
   */
  async createSession(req, res, next) {
    try {
      const { deviceInfo } = req.body || {};
      const userId = requireUserAccess(req, req.user.uid, { allowAdmin: false });
      const sessionId = await getSessionService().createSession(userId, deviceInfo || {});

      res.status(201).json({
        success: true,
        data: {
          sessionId,
          message: 'Session créée avec succès',
        },
      });
    } catch (error) {
      logger.error('Error in createSession controller', error);
      next(error);
    }
  }

  /**
   * GET /api/sessions/user/:userId
   * Récupère toutes les sessions d'un utilisateur
   */
  async getUserSessions(req, res, next) {
    try {
      const userId = requireUserAccess(req, req.params.userId);
      const sessions = await getSessionService().getUserSessions(userId);

      res.status(200).json({
        success: true,
        data: {
          sessions,
          count: sessions.length,
        },
      });
    } catch (error) {
      logger.error('Error in getUserSessions controller', error);
      next(error);
    }
  }

  /**
   * PUT /api/sessions/:sessionId/activity
   * Met à jour l'activité d'une session
   */
  async updateSessionActivity(req, res, next) {
    try {
      const { sessionId } = req.params;

      if (!sessionId) {
        throw new AppError('sessionId est requis', 400, 'MISSING_SESSION_ID');
      }

      await getSessionService().updateSessionActivity(sessionId, req.user.uid);

      res.status(200).json({
        success: true,
        message: 'Activité de session mise à jour',
      });
    } catch (error) {
      logger.error('Error in updateSessionActivity controller', error);
      next(error);
    }
  }

  /**
   * POST /api/sessions/:sessionId/invalidate
   * Invalide une session spécifique
   */
  async invalidateSession(req, res, next) {
    try {
      const { sessionId } = req.params;

      if (!sessionId) {
        throw new AppError('sessionId est requis', 400, 'MISSING_SESSION_ID');
      }

      await getSessionService().invalidateSession(sessionId, req.user.uid);

      res.status(200).json({
        success: true,
        message: 'Session invalidée avec succès',
      });
    } catch (error) {
      logger.error('Error in invalidateSession controller', error);
      next(error);
    }
  }

  /**
   * POST /api/sessions/user/:userId/invalidate-all
   * Invalide toutes les sessions d'un utilisateur
   */
  async invalidateAllUserSessions(req, res, next) {
    try {
      const userId = requireUserAccess(req, req.params.userId);
      const { reason } = req.body;
      const count = await getSessionService().invalidateAllUserSessions(userId, reason);

      res.status(200).json({
        success: true,
        data: {
          invalidatedCount: count,
          message: `${count} session(s) invalidée(s)`,
        },
      });
    } catch (error) {
      logger.error('Error in invalidateAllUserSessions controller', error);
      next(error);
    }
  }

  /**
   * POST /api/sessions/user/:userId/invalidate-others
   * Invalide toutes les sessions sauf l'actuelle
   */
  async invalidateOtherSessions(req, res, next) {
    try {
      const userId = requireUserAccess(req, req.params.userId, { allowAdmin: false });
      const { currentSessionId } = req.body;

      if (!currentSessionId) {
        throw new AppError('currentSessionId est requis', 400, 'MISSING_CURRENT_SESSION_ID');
      }

      const count = await getSessionService().invalidateOtherSessions(userId, currentSessionId);

      res.status(200).json({
        success: true,
        data: {
          invalidatedCount: count,
          message: `${count} autre(s) session(s) invalidée(s)`,
        },
      });
    } catch (error) {
      logger.error('Error in invalidateOtherSessions controller', error);
      next(error);
    }
  }

  /**
   * GET /api/sessions/:sessionId/validate
   * Vérifie si une session est valide
   */
  async validateSession(req, res, next) {
    try {
      const { sessionId } = req.params;

      if (!sessionId) {
        throw new AppError('sessionId est requis', 400, 'MISSING_SESSION_ID');
      }

      const isValid = await getSessionService().isSessionValid(sessionId, req.user.uid);

      res.status(200).json({
        success: true,
        data: {
          isValid,
          message: isValid ? 'Session valide' : 'Session invalide ou expirée',
        },
      });
    } catch (error) {
      logger.error('Error in validateSession controller', error);
      next(error);
    }
  }

  /**
   * POST /api/sessions/cleanup
   * Nettoie les sessions expirées
   */
  async cleanupExpiredSessions(req, res, next) {
    try {
      const count = await getSessionService().cleanupExpiredSessions();

      res.status(200).json({
        success: true,
        data: {
          cleanedCount: count,
          message: `${count} session(s) expirée(s) nettoyée(s)`,
        },
      });
    } catch (error) {
      logger.error('Error in cleanupExpiredSessions controller', error);
      next(error);
    }
  }

  /**
   * GET /api/sessions/user/:userId/stats
   * Récupère les statistiques de sessions d'un utilisateur
   */
  async getSessionStats(req, res, next) {
    try {
      const userId = requireUserAccess(req, req.params.userId);
      const stats = await getSessionService().getSessionStats(userId);

      res.status(200).json({
        success: true,
        data: stats,
      });
    } catch (error) {
      logger.error('Error in getSessionStats controller', error);
      next(error);
    }
  }

  /**
   * POST /api/sessions/user/:userId/mark-deleted
   * Marque un compte comme supprimé et invalide toutes les sessions
   */
  async markAccountAsDeleted(req, res, next) {
    try {
      const { userId } = req.params;

      if (!userId) {
        throw new AppError('userId est requis', 400, 'MISSING_USER_ID');
      }

      await getSessionService().markAccountAsDeleted(userId);

      res.status(200).json({
        success: true,
        message: 'Compte marqué comme supprimé et toutes les sessions invalidées',
      });
    } catch (error) {
      logger.error('Error in markAccountAsDeleted controller', error);
      next(error);
    }
  }
}

module.exports = new SessionController();
