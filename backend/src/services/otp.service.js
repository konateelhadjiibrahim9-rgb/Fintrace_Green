const admin = require('firebase-admin');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');
const { generateCode, assertConfigured, hashCode, codeMatches, contactKey, consumeRateLimit } = require('../utils/otpSecurity');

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

    // Limite de demandes de code : 5 par fenêtre de 15 minutes
    this.RATE_LIMIT_MAX = 5;
    this.RATE_LIMIT_WINDOW_MS = 15 * 60 * 1000;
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
   * Génère un code OTP aléatoire (générateur cryptographique)
   * @returns {string} Code OTP à 6 chiffres
   */
  generateOTP() {
    return generateCode();
  }

  /**
   * Décompte une demande de code pour une clé (utilisateur ou contact).
   * Compteur en transaction Firestore : fiable même avec plusieurs instances,
   * contrairement à un limiteur en mémoire. Refuse au-delà de la limite.
   * @param {string} key - Identifiant du compteur
   */
  async _consumeRateLimit(key) {
    const allowed = await consumeRateLimit(this.db, key, {
      max: this.RATE_LIMIT_MAX,
      windowMs: this.RATE_LIMIT_WINDOW_MS,
    });
    if (!allowed) {
      throw new AppError(
        'Trop de codes demandés. Veuillez réessayer dans quelques minutes.',
        429,
        'OTP_RATE_LIMITED',
      );
    }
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
      assertConfigured(); // avant tout décompte de quota

      // Limites par utilisateur ET par destinataire : empêche d'inonder un
      // numéro / une adresse, même depuis plusieurs comptes.
      await this._consumeRateLimit(`user_${userId}_${method}`);
      await this._consumeRateLimit(`contact_${contactKey(contact)}`);

      const sessionRef = this.db.collection('otpSessions').doc();
      const otp = this.generateOTP();
      const now = new Date();
      const expiryTime = new Date(now.getTime() + this.OTP_EXPIRY_MINUTES * 60000);

      // SÉCURITÉ: seule l'empreinte (HMAC) du code est stockée, jamais le code.
      const sessionData = {
        userId,
        otpHash: hashCode(sessionRef.id, otp),
        method, // 'email' ou 'sms'
        contact,
        attempts: 0,
        maxAttempts: this.MAX_ATTEMPTS,
        createdAt: now.toISOString(),
        expiresAt: expiryTime.toISOString(),
        verified: false,
        status: 'pending', // pending, verified, expired, failed, resended
      };

      await sessionRef.set(sessionData);

      logger.info(`Session OTP créée pour ${method}: ${this.maskContact(contact, method)}`);

      return {
        sessionId: sessionRef.id,
        // Uniquement pour l'envoi par e-mail/SMS par l'appelant : ne jamais
        // l'inclure dans une réponse API (voir canExposeOtp).
        otp,
        expiresAt: sessionData.expiresAt,
        method,
        contact: this.maskContact(contact, method),
      };
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Erreur création session OTP:', error.code === 'OTP_SECRET_MISSING' ? error.message : error);
      throw new AppError('Erreur lors de la création du code de vérification', 500, 'OTP_CREATION_ERROR');
    }
  }

  /**
   * Vérifie un code OTP
   *
   * Lecture, contrôle et décompte des tentatives se font dans UNE transaction :
   * des requêtes parallèles ne peuvent plus contourner la limite d'essais.
   * @param {string} sessionId - ID de la session OTP
   * @param {string} code - Code OTP saisi par l'utilisateur
   * @returns {Promise<Object>} Résultat de la vérification
   */
  async verifyOTP(sessionId, code) {
    try {
      this._ensureFirebase();
      const sessionRef = this.db.collection('otpSessions').doc(String(sessionId));
      const now = new Date();

      // La transaction RETOURNE les refus (au lieu de les lever) : lever
      // annulerait l'écriture du compteur de tentatives.
      const outcome = await this.db.runTransaction(async (tx) => {
        const snap = await tx.get(sessionRef);
        if (!snap.exists) {
          return { error: ['Session de vérification introuvable', 404, 'SESSION_NOT_FOUND'] };
        }
        const session = snap.data();

        if (session.verified) return { alreadyVerified: true };

        // Un code renvoyé annule l'ancien : l'ancienne session ne vaut plus rien.
        if (session.status === 'resended') {
          return { error: ['Ce code a été remplacé par un nouveau. Utilisez le dernier code reçu.', 400, 'OTP_SESSION_REPLACED'] };
        }

        if (now > new Date(session.expiresAt)) {
          tx.update(sessionRef, { status: 'expired' });
          return { error: ['Code de vérification expiré', 400, 'OTP_EXPIRED'] };
        }

        if (session.attempts >= session.maxAttempts) {
          tx.update(sessionRef, { status: 'failed' });
          return { error: ['Trop de tentatives échouées. Veuillez demander un nouveau code.', 400, 'OTP_MAX_ATTEMPTS'] };
        }

        const attempts = session.attempts + 1;

        if (!codeMatches(sessionRef.id, session, code)) {
          tx.update(sessionRef, {
            attempts,
            ...(attempts >= session.maxAttempts && { status: 'failed' }),
          });
          const remaining = session.maxAttempts - attempts;
          return {
            error: [
              `Code incorrect. ${remaining} tentative${remaining > 1 ? 's' : ''} restante${remaining > 1 ? 's' : ''}.`,
              400,
              'OTP_INVALID',
            ],
          };
        }

        tx.update(sessionRef, {
          attempts,
          verified: true,
          status: 'verified',
          verifiedAt: now.toISOString(),
        });
        return { session };
      });

      if (outcome.error) throw new AppError(...outcome.error);
      if (outcome.alreadyVerified) return { success: true, message: 'Compte déjà vérifié' };

      const { session } = outcome;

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
