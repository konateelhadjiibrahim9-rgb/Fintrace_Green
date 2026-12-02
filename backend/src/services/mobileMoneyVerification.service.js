/**
 * Service de vérification OTP pour l'ajout de comptes Mobile Money
 * Génère et vérifie les codes de confirmation envoyés par SMS
 */

const crypto = require('crypto');
const { getDb } = require('../config/firebase');
const smsService = require('./sms.service');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');
const {
  generateCode,
  assertConfigured,
  hashCode,
  codeMatches,
  contactKey,
  consumeRateLimit,
  canExposeOtp,
} = require('../utils/otpSecurity');

class MobileMoneyVerificationService {
  constructor() {
    // Lazy initialization - db will be set when needed
    this.db = null;
    this.collection = 'mobileMoneyVerificationSessions';
    this.otpExpiryMinutes = 10;
    this.maxAttempts = 3;
  }

  _ensureDb() {
    if (!this.db) {
      this.db = getDb();
    }
  }

  /**
   * Refuse l'accès à une session qui n'appartient pas à l'utilisateur.
   * Une session inexistante n'est pas traitée ici (l'appelant répond « introuvable »).
   */
  async assertSessionOwner(sessionId, userId) {
    this._ensureDb();
    const doc = await this.db.collection(this.collection).doc(String(sessionId)).get();
    if (doc.exists && doc.data().userId !== userId) {
      throw new AppError('Session de vérification introuvable', 404, 'SESSION_NOT_FOUND');
    }
  }

  /** Limite les envois de SMS : 5 par 15 minutes, par utilisateur et par numéro. */
  async _consumeSendQuota(userId, phoneNumber) {
    assertConfigured(); // échoue avant de consommer un quota
    const opts = { max: 5, windowMs: 15 * 60 * 1000 };
    const okUser = await consumeRateLimit(this.db, `mm_user_${userId}`, opts);
    const okPhone = await consumeRateLimit(this.db, `contact_${contactKey(phoneNumber)}`, opts);
    if (!okUser || !okPhone) {
      throw new AppError('Trop de codes demandés. Veuillez réessayer dans quelques minutes.', 429, 'OTP_RATE_LIMITED');
    }
  }

  /**
   * Génère un code OTP à 6 chiffres
   */
  generateOTP() {
    return generateCode();
  }

  /**
   * Crée une session de vérification pour l'ajout d'un compte Mobile Money
   */
  async createVerificationSession({
    userId,
    phoneNumber,
    provider, // orangeMoney, mtnMobileMoney, moovMoney, wave
    accountData,
  }) {
    try {
      this._ensureDb();
      await this._consumeSendQuota(userId, phoneNumber);
      const sessionId = crypto.randomUUID();
      const otp = this.generateOTP();
      const now = new Date();
      const expiresAt = new Date(now.getTime() + this.otpExpiryMinutes * 60 * 1000);

      const sessionData = {
        sessionId,
        userId,
        phoneNumber,
        provider,
        accountData,
        otpHash: hashCode(sessionId, otp), // jamais le code en clair
        attempts: 0,
        verified: false,
        createdAt: now.toISOString(),
        expiresAt: expiresAt.toISOString(),
        status: 'pending', // pending, verified, expired, failed
      };

      // Sauvegarder la session dans Firestore
      await this.db.collection(this.collection).doc(sessionId).set(sessionData);

      // Envoyer le SMS
      const smsResult = await this.sendVerificationSMS(phoneNumber, otp, provider);

      if (!smsResult.success) {
        logger.error('Failed to send verification SMS', { error: smsResult.error });
        // En mode développement ou si SMS non configuré, on retourne quand même la session pour les tests
        if (process.env.NODE_ENV !== 'development' && smsResult.provider !== 'mock') {
          throw new Error('Failed to send verification SMS');
        }
        // Si mode mock, logger le code pour les tests
        if (smsResult.provider === 'mock' && canExposeOtp()) {
          logger.info(`[SMS MOCK] Code OTP pour ${this.maskPhoneNumber(phoneNumber)}: ${otp}`);
        }
      }

      logger.info(`Verification session created for MM account addition`, {
        sessionId,
        userId,
        phoneNumber: this.maskPhoneNumber(phoneNumber),
        provider,
      });

      return {
        success: true,
        sessionId,
        message: `Code de vérification envoyé par SMS au ${this.maskPhoneNumber(phoneNumber)}`,
        expiresAt: expiresAt.toISOString(),
        // Le code n'est renvoyé que si EXPOSE_DEV_OTP=true en développement
        ...(canExposeOtp() && { code: otp }),
      };
    } catch (error) {
      logger.error('Error creating verification session', error);
      throw error;
    }
  }

  /**
   * Vérifie le code OTP saisi
   */
  async verifyOTP(sessionId, code) {
    try {
      this._ensureDb();
      const sessionRef = this.db.collection(this.collection).doc(String(sessionId));
      const now = new Date();

      // Lecture, contrôle et décompte des tentatives dans UNE transaction :
      // des requêtes parallèles ne peuvent plus contourner la limite d'essais.
      const outcome = await this.db.runTransaction(async (tx) => {
        const snap = await tx.get(sessionRef);
        if (!snap.exists) {
          return { response: { success: false, message: 'Session de vérification introuvable' } };
        }
        const session = snap.data();

        if (session.verified) {
          return {
            response: {
              success: true,
              message: 'Compte déjà vérifié',
              data: { sessionId, verified: true, accountData: session.accountData },
            },
          };
        }

        if (now > new Date(session.expiresAt)) {
          tx.update(sessionRef, { status: 'expired' });
          return {
            response: {
              success: false,
              message: 'Le code de vérification a expiré. Veuillez demander un nouveau code.',
              expired: true,
            },
          };
        }

        if (session.attempts >= this.maxAttempts) {
          tx.update(sessionRef, { status: 'failed' });
          return {
            response: {
              success: false,
              message: 'Nombre maximum de tentatives atteint. Veuillez demander un nouveau code.',
              maxAttemptsReached: true,
            },
          };
        }

        const attempts = session.attempts + 1;

        if (!codeMatches(sessionRef.id, session, code)) {
          tx.update(sessionRef, {
            attempts,
            ...(attempts >= this.maxAttempts && { status: 'failed' }),
          });
          const remainingAttempts = this.maxAttempts - attempts;
          return {
            response: {
              success: false,
              message: `Code incorrect. Il vous reste ${remainingAttempts} tentative${remainingAttempts > 1 ? 's' : ''}.`,
              remainingAttempts,
            },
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

      if (outcome.response) return outcome.response;
      const { session } = outcome;

      logger.info(`MM account verification successful`, {
        sessionId,
        userId: session.userId,
        provider: session.provider,
      });

      return {
        success: true,
        message: 'Compte Mobile Money vérifié avec succès',
        data: {
          sessionId,
          verified: true,
          accountData: session.accountData,
          phoneNumber: session.phoneNumber,
          provider: session.provider,
        },
      };
    } catch (error) {
      logger.error('Error verifying OTP', error);
      throw error;
    }
  }

  /**
   * Renvoie un nouveau code OTP
   */
  async resendOTP(sessionId) {
    try {
      this._ensureDb();
      const sessionRef = this.db.collection(this.collection).doc(sessionId);
      const sessionDoc = await sessionRef.get();

      if (!sessionDoc.exists) {
        return {
          success: false,
          message: 'Session de vérification introuvable',
        };
      }

      const session = sessionDoc.data();

      // Vérifier si déjà vérifié
      if (session.verified) {
        return {
          success: false,
          message: 'Ce compte a déjà été vérifié',
        };
      }

      await this._consumeSendQuota(session.userId, session.phoneNumber);

      // Générer nouveau code
      const newOtp = this.generateOTP();
      const now = new Date();
      const newExpiresAt = new Date(now.getTime() + this.otpExpiryMinutes * 60 * 1000);

      // Mettre à jour la session
      await sessionRef.update({
        otpHash: hashCode(sessionRef.id, newOtp),
        otp: null, // efface un éventuel code en clair d'une ancienne session
        attempts: 0,
        createdAt: now.toISOString(),
        expiresAt: newExpiresAt.toISOString(),
        status: 'pending',
      });

      // Renvoyer le SMS
      const smsResult = await this.sendVerificationSMS(session.phoneNumber, newOtp, session.provider);

      if (!smsResult.success) {
        logger.error('Failed to resend verification SMS', { error: smsResult.error });
      }

      logger.info(`Verification OTP resent for MM account`, {
        sessionId,
        phoneNumber: this.maskPhoneNumber(session.phoneNumber),
      });

      return {
        success: true,
        message: `Nouveau code envoyé au ${this.maskPhoneNumber(session.phoneNumber)}`,
        expiresAt: newExpiresAt.toISOString(),
        ...(canExposeOtp() && { code: newOtp }),
      };
    } catch (error) {
      logger.error('Error resending OTP', error);
      throw error;
    }
  }

  /**
   * Envoie le SMS de vérification
   */
  async sendVerificationSMS(phoneNumber, otp, provider) {
    try {
      this._ensureDb();
      const providerNames = {
        orangeMoney: 'Orange Money',
        mtnMobileMoney: 'MTN Mobile Money',
        moovMoney: 'Moov Money',
        wave: 'Wave',
      };

      const fullName = providerNames[provider] || 'Mobile Money';

      return await smsService.sendOTPSMS(phoneNumber, otp, fullName);
    } catch (error) {
      logger.error('Error sending verification SMS', error);
      throw error;
    }
  }

  /**
   * Masque le numéro de téléphone pour l'affichage
   */
  maskPhoneNumber(phone) {
    if (!phone || phone.length < 4) return phone;
    return phone.substring(0, phone.length - 4).replace(/./g, '*') + phone.substring(phone.length - 4);
  }

  /**
   * Nettoie les sessions expirées (à appeler périodiquement)
   */
  async cleanupExpiredSessions() {
    try {
      this._ensureDb();
      const now = new Date().toISOString();
      const expiredSessions = await this.db
        .collection(this.collection)
        .where('expiresAt', '<', now)
        .where('status', '==', 'pending')
        .get();

      const batch = this.db.batch();
      let count = 0;

      expiredSessions.forEach((doc) => {
        batch.update(doc.ref, { status: 'expired' });
        count++;
      });

      await batch.commit();

      if (count > 0) {
        logger.info(`Cleaned up ${count} expired MM verification sessions`);
      }

      return count;
    } catch (error) {
      logger.error('Error cleaning up expired sessions', error);
      throw error;
    }
  }

  /**
   * Récupère le statut d'une session
   */
  async getSessionStatus(sessionId) {
    try {
      this._ensureDb();
      const sessionDoc = await this.db.collection(this.collection).doc(sessionId).get();

      if (!sessionDoc.exists) {
        return { exists: false };
      }

      const session = sessionDoc.data();
      const now = new Date();
      const expiresAt = new Date(session.expiresAt);

      return {
        exists: true,
        sessionId,
        status: session.status,
        verified: session.verified,
        attempts: session.attempts,
        maxAttempts: this.maxAttempts,
        remainingAttempts: this.maxAttempts - session.attempts,
        expired: now > expiresAt,
        expiresAt: session.expiresAt,
        phoneNumber: this.maskPhoneNumber(session.phoneNumber),
        provider: session.provider,
      };
    } catch (error) {
      logger.error('Error getting session status', error);
      throw error;
    }
  }
}

module.exports = new MobileMoneyVerificationService();
