const admin = require('firebase-admin');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

/**
 * Service de gestion des codes OTP (One-Time Password)
 * pour la vérification des comptes utilisateurs
 */
class OTPService {
  constructor() {
    // Lazy initialization - db and auth will be set when needed
    this.db = null;
    this.auth = null;

    // Configuration OTP
    this.OTP_EXPIRY_MINUTES = 10;
    this.OTP_LENGTH = 6;
    this.MAX_ATTEMPTS = 3;
  }

  _ensureFirebase() {
    if (!this.db) {
      this.db = admin.firestore();
    }
    if (!this.auth) {
      this.auth = admin.auth();
    }
  }

  /**
   * Génère un code OTP aléatoire
   * @returns {string} Code OTP à 6 chiffres
   */
  generateOTP() {
    const digits = '0123456789';
    let otp = '';
    for (let i = 0; i < this.OTP_LENGTH; i++) {
      otp += digits[Math.floor(Math.random() * 10)];
    }
    return otp;
  }

  /**
   * Crée une session de vérification OTP pour un utilisateur
   * @param {string} userId - ID de l'utilisateur
   * @param {string} method - Méthode de vérification ('email' ou 'sms')
   * @param {string} contact - Email ou numéro de téléphone
   * @returns {Promise<Object>} Session OTP créée
   */
  async createVerificationSession(userId, method, contact) {
    try {
      this._ensureFirebase();
      const otp = this.generateOTP();
      const now = new Date();
      const expiryTime = new Date(now.getTime() + this.OTP_EXPIRY_MINUTES * 60000);

      const sessionData = {
        userId,
        otp,
        method, // 'email' ou 'sms'
        contact,
        attempts: 0,
        maxAttempts: this.MAX_ATTEMPTS,
        createdAt: now.toISOString(),
        expiresAt: expiryTime.toISOString(),
        verified: false,
        status: 'pending', // pending, verified, expired, failed
      };

      // Stocker la session dans Firestore
      const sessionRef = this.db.collection('otpSessions').doc();
      await sessionRef.set(sessionData);

      logger.info(`Session OTP créée pour ${method}: ${contact.substring(0, 3)}...`);

      return {
        sessionId: sessionRef.id,
        otp, // Retourné pour les tests (en production, ne pas exposer)
        expiresAt: sessionData.expiresAt,
        method,
        contact: this.maskContact(contact, method),
      };
    } catch (error) {
      logger.error('Erreur création session OTP:', error);
      throw new AppError('Erreur lors de la création du code de vérification', 500, 'OTP_CREATION_ERROR');
    }
  }

  /**
   * Vérifie un code OTP
   * @param {string} sessionId - ID de la session OTP
   * @param {string} code - Code OTP saisi par l'utilisateur
   * @returns {Promise<Object>} Résultat de la vérification
   */
  async verifyOTP(sessionId, code) {
    try {
      this._ensureFirebase();
      const sessionRef = this.db.collection('otpSessions').doc(sessionId);
      const sessionDoc = await sessionRef.get();

      if (!sessionDoc.exists) {
        throw new AppError('Session de vérification introuvable', 404, 'SESSION_NOT_FOUND');
      }

      const session = sessionDoc.data();

      // Vérifier si déjà vérifié
      if (session.verified) {
        return { success: true, message: 'Compte déjà vérifié' };
      }

      // Vérifier expiration
      const now = new Date();
      const expiryTime = new Date(session.expiresAt);
      if (now > expiryTime) {
        await sessionRef.update({ status: 'expired' });
        throw new AppError('Code de vérification expiré', 400, 'OTP_EXPIRED');
      }

      // Vérifier nombre de tentatives
      if (session.attempts >= session.maxAttempts) {
        await sessionRef.update({ status: 'failed' });
        throw new AppError('Trop de tentatives échouées. Veuillez demander un nouveau code.', 400, 'OTP_MAX_ATTEMPTS');
      }

      // Incrémenter les tentatives
      await sessionRef.update({ attempts: session.attempts + 1 });

      // Vérifier le code
      if (session.otp !== code) {
        const remainingAttempts = session.maxAttempts - (session.attempts + 1);
        throw new AppError(
          `Code incorrect. ${remainingAttempts} tentative${remainingAttempts > 1 ? 's' : ''} restante${remainingAttempts > 1 ? 's' : ''}.`,
          400,
          'OTP_INVALID'
        );
      }

      // Code correct - Marquer comme vérifié
      await sessionRef.update({
        verified: true,
        status: 'verified',
        verifiedAt: now.toISOString(),
      });

      // Mettre à jour le profil utilisateur
      await this.db.collection('users').doc(session.userId).update({
        emailVerified: session.method === 'email',
        phoneVerified: session.method === 'sms',
        verificationStatus: 'verified',
        verifiedAt: now.toISOString(),
        updatedAt: now.toISOString(),
      });

      // Mettre à jour Firebase Auth
      if (session.method === 'email') {
        await this.auth.updateUser(session.userId, { emailVerified: true });
      }

      logger.info(`OTP vérifié avec succès pour user: ${session.userId}`);

      return {
        success: true,
        message: 'Compte vérifié avec succès',
        method: session.method,
        userId: session.userId,
      };
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Erreur vérification OTP:', error);
      throw new AppError('Erreur lors de la vérification du code', 500, 'OTP_VERIFICATION_ERROR');
    }
  }

  /**
   * Renvoie un nouveau code OTP
   * @param {string} sessionId - ID de la session précédente
   * @returns {Promise<Object>} Nouvelle session OTP
   */
  async resendOTP(sessionId) {
    try {
      this._ensureFirebase();
      const oldSessionRef = this.db.collection('otpSessions').doc(sessionId);
      const oldSessionDoc = await oldSessionRef.get();

      if (!oldSessionDoc.exists) {
        throw new AppError('Session introuvable', 404, 'SESSION_NOT_FOUND');
      }

      const oldSession = oldSessionDoc.data();

      // Créer une nouvelle session
      const newSession = await this.createVerificationSession(
        oldSession.userId,
        oldSession.method,
        oldSession.contact
      );

      // Marquer l'ancienne session comme remplacée
      await oldSessionRef.update({ status: 'resended', replacedBy: newSession.sessionId });

      logger.info(`OTP renvoyé pour user: ${oldSession.userId}`);

      return newSession;
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Erreur renvoi OTP:', error);
      throw new AppError('Erreur lors du renvoi du code', 500, 'OTP_RESEND_ERROR');
    }
  }

  /**
   * Refuse l'accès à une session OTP qui n'appartient pas à l'utilisateur.
   * Une session inexistante n'est pas traitée ici : l'appelant renvoie alors
   * sa propre erreur « session introuvable », sans révéler l'existence d'une
   * session appartenant à quelqu'un d'autre.
   * @param {string} sessionId - ID de la session
   * @param {string} userId - UID authentifié
   */
  async assertSessionOwner(sessionId, userId) {
    this._ensureFirebase();
    const sessionDoc = await this.db.collection('otpSessions').doc(String(sessionId)).get();
    if (sessionDoc.exists && sessionDoc.data().userId !== userId) {
      throw new AppError('Session introuvable', 404, 'SESSION_NOT_FOUND');
    }
  }

  /**
   * Récupère le statut d'une session OTP
   * @param {string} sessionId - ID de la session
   * @returns {Promise<Object>} Statut de la session
   */
  async getSessionStatus(sessionId) {
    try {
      this._ensureFirebase();
      const sessionDoc = await this.db.collection('otpSessions').doc(sessionId).get();
      
      if (!sessionDoc.exists) {
        throw new AppError('Session introuvable', 404, 'SESSION_NOT_FOUND');
      }

      const session = sessionDoc.data();
      const now = new Date();
      const expiryTime = new Date(session.expiresAt);
      const isExpired = now > expiryTime;

      return {
        sessionId,
        status: session.status,
        method: session.method,
        contact: this.maskContact(session.contact, session.method),
        attempts: session.attempts,
        maxAttempts: session.maxAttempts,
        remainingAttempts: session.maxAttempts - session.attempts,
        isExpired,
        expiresAt: session.expiresAt,
        verified: session.verified,
      };
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Erreur récupération statut OTP:', error);
      throw new AppError('Erreur lors de la récupération du statut', 500, 'OTP_STATUS_ERROR');
    }
  }

  /**
   * Masque un contact (email ou téléphone) pour l'affichage
   * @param {string} contact - Email ou numéro de téléphone
   * @param {string} method - Type de contact ('email' ou 'sms')
   * @returns {string} Contact masqué
   */
  maskContact(contact, method) {
    if (method === 'email') {
      const [localPart, domain] = contact.split('@');
      const maskedLocal = localPart.charAt(0) + '***' + localPart.charAt(localPart.length - 1);
      return `${maskedLocal}@${domain}`;
    } else if (method === 'sms') {
      return contact.slice(0, -4).replace(/./g, '*') + contact.slice(-4);
    }
    return contact;
  }

  /**
   * Nettoie les sessions OTP expirées
   * @returns {Promise<number>} Nombre de sessions nettoyées
   */
  async cleanupExpiredSessions() {
    try {
      this._ensureFirebase();
      const now = new Date().toISOString();
      const expiredSessions = await this.db
        .collection('otpSessions')
        .where('expiresAt', '<', now)
        .where('status', 'in', ['pending', 'failed'])
        .get();

      const batch = this.db.batch();
      let count = 0;

      expiredSessions.forEach((doc) => {
        batch.update(doc.ref, { status: 'expired' });
        count++;
      });

      if (count > 0) {
        await batch.commit();
        logger.info(`${count} sessions OTP expirées nettoyées`);
      }

      return count;
    } catch (error) {
      logger.error('Erreur nettoyage sessions OTP:', error);
      return 0;
    }
  }
}

module.exports = new OTPService();
