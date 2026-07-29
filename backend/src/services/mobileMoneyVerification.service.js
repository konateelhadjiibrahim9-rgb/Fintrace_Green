/**
 * Service de vérification OTP pour l'ajout de comptes Mobile Money
 * Génère et vérifie les codes de confirmation envoyés par SMS
 */

const crypto = require('crypto');
const { getDb } = require('../config/firebase');
const smsService = require('./sms.service');
const logger = require('../utils/logger');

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
   * Génère un code OTP à 6 chiffres
   */
  generateOTP() {
    return Math.floor(100000 + Math.random() * 900000).toString();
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
        otp,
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
        if (smsResult.provider === 'mock') {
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
        // En développement, retourner le code pour les tests
        ...(process.env.NODE_ENV === 'development' && { code: otp }),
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
          success: true,
          message: 'Compte déjà vérifié',
          data: {
            sessionId,
            verified: true,
            accountData: session.accountData,
          },
        };
      }

      // Vérifier expiration
      const now = new Date();
      const expiresAt = new Date(session.expiresAt);
      if (now > expiresAt) {
        await sessionRef.update({ status: 'expired' });
        return {
          success: false,
          message: 'Le code de vérification a expiré. Veuillez demander un nouveau code.',
          expired: true,
        };
      }

      // Vérifier nombre de tentatives
      if (session.attempts >= this.maxAttempts) {
        await sessionRef.update({ status: 'failed' });
        return {
          success: false,
          message: 'Nombre maximum de tentatives atteint. Veuillez demander un nouveau code.',
          maxAttemptsReached: true,
        };
      }

      // Incrémenter les tentatives
      await sessionRef.update({ attempts: session.attempts + 1 });

      // Vérifier le code
      if (session.otp !== code) {
        const remainingAttempts = this.maxAttempts - (session.attempts + 1);
        return {
          success: false,
          message: `Code incorrect. Il vous reste ${remainingAttempts} tentative${remainingAttempts > 1 ? 's' : ''}.`,
          remainingAttempts,
        };
      }

      // Code correct - marquer comme vérifié
      await sessionRef.update({
        verified: true,
        status: 'verified',
        verifiedAt: now.toISOString(),
      });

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

      // Générer nouveau code
      const newOtp = this.generateOTP();
      const now = new Date();
      const newExpiresAt = new Date(now.getTime() + this.otpExpiryMinutes * 60 * 1000);

      // Mettre à jour la session
      await sessionRef.update({
        otp: newOtp,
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
        ...(process.env.NODE_ENV === 'development' && { code: newOtp }),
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

      const message = `FinTrace Green - Code de vérification pour votre compte ${providerNames[provider] || 'Mobile Money'}: ${otp}. Valide pendant 10 minutes. Ne partagez ce code avec personne.`;

      return await smsService.sendSMS({
        to: phoneNumber,
        message,
      });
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
