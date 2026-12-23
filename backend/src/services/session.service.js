/**
 * Service de gestion des sessions utilisateurs
 * Permet de tracker et invalider les sessions actives sur tous les appareils
 */

const { getDb, getAuth } = require('../config/firebase');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

class SessionService {
  constructor() {
    // Lazy initialization - db and auth will be set when needed
    this.db = null;
    this.auth = null;
    this.sessionsCollection = 'userSessions';
  }

  _ensureFirebase() {
    if (!this.db) {
      this.db = getDb();
    }
    if (!this.auth) {
      this.auth = getAuth();
    }
  }

  /**
   * Crée une nouvelle session pour un utilisateur
   */
  async createSession(userId, deviceInfo = {}) {
    try {
      this._ensureFirebase();
      const sessionId = `${userId}_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
      
      const sessionData = {
        sessionId,
        userId,
        deviceInfo: {
          platform: deviceInfo.platform || 'unknown',
          deviceType: deviceInfo.deviceType || 'unknown',
          deviceName: deviceInfo.deviceName || 'Unknown Device',
          os: deviceInfo.os || 'unknown',
          appVersion: deviceInfo.appVersion || '1.0.0',
        },
        isActive: true,
        isValid: true,
        createdAt: new Date().toISOString(),
        lastActivityAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString(), // 30 jours
        ipAddress: deviceInfo.ipAddress || null,
        location: deviceInfo.location || null,
      };

      await this.db.collection(this.sessionsCollection).doc(sessionId).set(sessionData);

      logger.info(`Session créée: ${sessionId} pour user: ${userId}`);
      return sessionId;
    } catch (error) {
      logger.error('Erreur création session', error);
      throw error;
    }
  }

  async _getOwnedSessionRef(sessionId, userId) {
    this._ensureFirebase();
    const ref = this.db.collection(this.sessionsCollection).doc(sessionId);
    const snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?.userId !== userId) {
      throw new AppError('Session introuvable ou non autorisée', 403, 'SESSION_FORBIDDEN');
    }
    return ref;
  }

  /**
   * Récupère toutes les sessions actives d'un utilisateur
   */
  async getUserSessions(userId) {
    try {
      this._ensureFirebase();
      const snapshot = await this.db
        .collection(this.sessionsCollection)
        .where('userId', '==', userId)
        .where('isActive', '==', true)
        .where('isValid', '==', true)
        .orderBy('lastActivityAt', 'desc')
        .get();

      const sessions = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));

      return sessions;
    } catch (error) {
      logger.error('Erreur récupération sessions', error);
      throw error;
    }
  }

  /**
   * Met à jour l'activité d'une session
   */
  async updateSessionActivity(sessionId, userId) {
    try {
      const ref = await this._getOwnedSessionRef(sessionId, userId);
      await ref.update({
        lastActivityAt: new Date().toISOString(),
      });
    } catch (error) {
      logger.error('Erreur mise à jour activité session', error);
      // Ne pas throw car c'est non-critique
    }
  }

  /**
   * Invalide une session spécifique
   */
  async invalidateSession(sessionId, userId) {
    try {
      const ref = await this._getOwnedSessionRef(sessionId, userId);
      await ref.update({
        isValid: false,
        isActive: false,
        invalidatedAt: new Date().toISOString(),
        invalidationReason: 'user_logout',
      });

      logger.info(`Session invalidée: ${sessionId}`);
      return true;
    } catch (error) {
      logger.error('Erreur invalidation session', error);
      throw error;
    }
  }

  /**
   * Invalide TOUTES les sessions d'un utilisateur (déconnexion complète)
   */
  async invalidateAllUserSessions(userId, reason = 'account_deleted') {
    try {
      this._ensureFirebase();
      const snapshot = await this.db
        .collection(this.sessionsCollection)
        .where('userId', '==', userId)
        .where('isActive', '==', true)
        .get();

      const batch = this.db.batch();
      snapshot.docs.forEach(doc => {
        batch.update(doc.ref, {
          isValid: false,
          isActive: false,
          invalidatedAt: new Date().toISOString(),
          invalidationReason: reason,
        });
      });

      await batch.commit();

      logger.info(`Toutes les sessions invalidées pour user: ${userId} (${snapshot.size} sessions)`);
      return snapshot.size;
    } catch (error) {
      logger.error('Erreur invalidation sessions utilisateur', error);
      throw error;
    }
  }

  /**
   * Invalide toutes les sessions sauf la session actuelle
   */
  async invalidateOtherSessions(userId, currentSessionId) {
    try {
      this._ensureFirebase();
      const snapshot = await this.db
        .collection(this.sessionsCollection)
        .where('userId', '==', userId)
        .where('isActive', '==', true)
        .get();

      const batch = this.db.batch();
      let invalidatedCount = 0;

      snapshot.docs.forEach(doc => {
        if (doc.id !== currentSessionId) {
          batch.update(doc.ref, {
            isValid: false,
            isActive: false,
            invalidatedAt: new Date().toISOString(),
            invalidationReason: 'other_sessions_invalidated',
          });
          invalidatedCount++;
        }
      });

      await batch.commit();

      logger.info(`Sessions autres invalidées pour user: ${userId} (${invalidatedCount} sessions)`);
      return invalidatedCount;
    } catch (error) {
      logger.error('Erreur invalidation autres sessions', error);
      throw error;
    }
  }

  /**
   * Vérifie si une session est valide
   */
  async isSessionValid(sessionId, userId) {
    try {
      this._ensureFirebase();
      const doc = await this.db.collection(this.sessionsCollection).doc(sessionId).get();

      if (!doc.exists || doc.data()?.userId !== userId) {
        return false;
      }

      const session = doc.data();

      // Vérifier si la session est active et valide
      if (!session.isActive || !session.isValid) {
        return false;
      }

      // Vérifier l'expiration
      if (new Date(session.expiresAt) < new Date()) {
        await this.invalidateSession(sessionId, userId);
        return false;
      }

      return true;
    } catch (error) {
      logger.error('Erreur vérification session', error);
      return false;
    }
  }

  /**
   * Nettoie les sessions expirées
   */
  async cleanupExpiredSessions() {
    try {
      this._ensureFirebase();
      const now = new Date();
      const snapshot = await this.db
        .collection(this.sessionsCollection)
        .where('expiresAt', '<', now.toISOString())
        .where('isActive', '==', true)
        .get();

      const batch = this.db.batch();
      snapshot.docs.forEach(doc => {
        batch.update(doc.ref, {
          isActive: false,
          isValid: false,
          invalidatedAt: now.toISOString(),
          invalidationReason: 'expired',
        });
      });

      await batch.commit();

      logger.info(`Sessions expirées nettoyées: ${snapshot.size}`);
      return snapshot.size;
    } catch (error) {
      logger.error('Erreur nettoyage sessions expirées', error);
      throw error;
    }
  }

  /**
   * Supprime toutes les sessions d'un utilisateur (lors de la suppression du compte)
   */
  async deleteUserSessions(userId) {
    try {
      this._ensureFirebase();
      const snapshot = await this.db
        .collection(this.sessionsCollection)
        .where('userId', '==', userId)
        .get();

      const batch = this.db.batch();
      snapshot.docs.forEach(doc => {
        batch.delete(doc.ref);
      });

      await batch.commit();

      logger.info(`Sessions supprimées pour user: ${userId} (${snapshot.size} sessions)`);
      return snapshot.size;
    } catch (error) {
      logger.error('Erreur suppression sessions utilisateur', error);
      throw error;
    }
  }

  /**
   * Marque un compte comme supprimé et invalide toutes les sessions
   */
  async markAccountAsDeleted(userId) {
    try {
      this._ensureFirebase();
      // Invalider toutes les sessions
      await this.invalidateAllUserSessions(userId, 'account_deleted');

      // Marquer l'utilisateur comme supprimé dans Firestore
      await this.db.collection('users').doc(userId).update({
        status: 'deleted',
        deletedAt: new Date().toISOString(),
        isActive: false,
      });

      logger.info(`Compte marqué comme supprimé: ${userId}`);
      return true;
    } catch (error) {
      logger.error('Erreur marquage compte supprimé', error);
      throw error;
    }
  }

  /**
   * Récupère les statistiques de sessions d'un utilisateur
   */
  async getSessionStats(userId) {
    try {
      this._ensureFirebase();
      const activeSnapshot = await this.db
        .collection(this.sessionsCollection)
        .where('userId', '==', userId)
        .where('isActive', '==', true)
        .where('isValid', '==', true)
        .get();

      const totalSnapshot = await this.db
        .collection(this.sessionsCollection)
        .where('userId', '==', userId)
        .get();

      return {
        activeSessions: activeSnapshot.size,
        totalSessions: totalSnapshot.size,
        devices: activeSnapshot.docs.map(doc => doc.data().deviceInfo),
      };
    } catch (error) {
      logger.error('Erreur statistiques sessions', error);
      throw error;
    }
  }
}

module.exports = SessionService;
