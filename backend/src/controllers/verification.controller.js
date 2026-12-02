const otpService = require('../services/otp.service');
const { canExposeOtp } = require('../utils/otpSecurity');
const emailService = require('../services/email.service');
const smsService = require('../services/sms.service');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

/**
 * Contrôleur de vérification par OTP
 * Gère l'envoi et la vérification des codes OTP
 */
class VerificationController {
  /**
   * Envoie un code OTP par email ou SMS
   * POST /api/verification/send-otp
   */
  async sendOTP(req, res, next) {
    try {
      const { method, contact, fullName } = req.body;
      // SÉCURITÉ: l'identité vient du jeton vérifié, jamais du corps de la requête.
      const userId = req.user.uid;
      if (req.body.userId && req.body.userId !== userId) {
        throw new AppError('Accès refusé à cette ressource', 403, 'FORBIDDEN_RESOURCE');
      }

      // Validation des paramètres
      if (!method || !contact) {
        throw new AppError('Paramètres manquants: method, contact', 400, 'MISSING_PARAMS');
      }

      if (!['email', 'sms'].includes(method)) {
        throw new AppError('Méthode invalide. Utilisez "email" ou "sms"', 400, 'INVALID_METHOD');
      }

      // Vérifier si l'email est déjà vérifié
      if (method === 'email') {
        const userDoc = await otpService.db.collection('users').doc(userId).get();
        if (userDoc.exists && userDoc.data().emailVerified) {
          return res.status(200).json({
            success: true,
            message: 'Email déjà vérifié',
            alreadyVerified: true,
          });
        }
      }

      // Vérifier si le téléphone est déjà vérifié
      if (method === 'sms') {
        const userDoc = await otpService.db.collection('users').doc(userId).get();
        if (userDoc.exists && userDoc.data().phoneVerified) {
          return res.status(200).json({
            success: true,
            message: 'Numéro de téléphone déjà vérifié',
            alreadyVerified: true,
          });
        }
      }

      // Créer une session OTP
      const session = await otpService.createVerificationSession(userId, method, contact);

      // Envoyer le code selon la méthode choisie
      try {
        if (method === 'email') {
          await emailService.sendOTPEmail(contact, session.otp, fullName);
        } else if (method === 'sms') {
          // Vérifier la validité du numéro
          if (!smsService.isValidPhoneNumber(contact)) {
            throw new AppError('Numéro de téléphone invalide', 400, 'INVALID_PHONE');
          }
          await smsService.sendOTPSMS(contact, session.otp, fullName);
        }
      } catch (sendError) {
        // Si l'envoi échoue, supprimer la session
        logger.error('Erreur envoi OTP:', sendError);
        await otpService.db.collection('otpSessions').doc(session.sessionId).delete();
        throw new AppError(
          `Erreur lors de l'envoi du code ${method === 'email' ? 'email' : 'SMS'}`,
          500,
          'SEND_ERROR'
        );
      }

      // En production, ne pas retourner le code OTP
      const exposeDevOtp = canExposeOtp();
      
      logger.info(`OTP envoyé via ${method} à ${otpService.maskContact(contact, method)}`);

      res.status(200).json({
        success: true,
        message: `Code de vérification envoyé par ${method === 'email' ? 'email' : 'SMS'}`,
        data: {
          sessionId: session.sessionId,
          method: session.method,
          contact: session.contact, // Masqué
          expiresAt: session.expiresAt,
          // En développement uniquement
          ...(exposeDevOtp && { otp: session.otp, _note: 'OTP visible car EXPOSE_DEV_OTP=true en développement' }),
        },
      });
    } catch (error) {
      next(error);
    }
  }

  /**
   * Vérifie un code OTP
   * POST /api/verification/verify-otp
   */
  async verifyOTP(req, res, next) {
    try {
      const { sessionId, code } = req.body;

      if (!sessionId || !code) {
        throw new AppError('Paramètres manquants: sessionId, code', 400, 'MISSING_PARAMS');
      }

      await otpService.assertSessionOwner(sessionId, req.user.uid);

      // Vérifier le code
      const result = await otpService.verifyOTP(sessionId, code);

      // Envoyer email de confirmation si vérification par email
      if (result.method === 'email' && result.success) {
        try {
          const userDoc = await otpService.db.collection('users').doc(result.userId).get();
          if (userDoc.exists) {
            const userData = userDoc.data();
            await emailService.sendVerificationSuccessEmail(
              userData.email,
              userData.fullName || userData.displayName
            );
          }
        } catch (emailError) {
          logger.error('Erreur envoi email de confirmation:', emailError);
          // Ne pas bloquer la réponse si l'email de confirmation échoue
        }
      }

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          verified: true,
          method: result.method,
          userId: result.userId,
        },
      });
    } catch (error) {
      next(error);
    }
  }

  /**
   * Renvoie un nouveau code OTP
   * POST /api/verification/resend-otp
   */
  async resendOTP(req, res, next) {
    try {
      const { sessionId, fullName } = req.body;

      if (!sessionId) {
        throw new AppError('Paramètre manquant: sessionId', 400, 'MISSING_PARAMS');
      }

      await otpService.assertSessionOwner(sessionId, req.user.uid);

      // Récupérer l'ancienne session pour les informations
      const oldSessionRef = otpService.db.collection('otpSessions').doc(sessionId);
      const oldSessionDoc = await oldSessionRef.get();

      if (!oldSessionDoc.exists) {
        throw new AppError('Session introuvable', 404, 'SESSION_NOT_FOUND');
      }

      const oldSession = oldSessionDoc.data();

      // Vérifier si la session n'est pas déjà vérifiée
      if (oldSession.verified) {
        return res.status(400).json({
          success: false,
          message: 'Cette session est déjà vérifiée',
          code: 'ALREADY_VERIFIED',
        });
      }

      // Créer une nouvelle session
      const newSession = await otpService.createVerificationSession(
        oldSession.userId,
        oldSession.method,
        oldSession.contact
      );

      // Envoyer le nouveau code
      try {
        if (oldSession.method === 'email') {
          await emailService.sendOTPEmail(oldSession.contact, newSession.otp, fullName);
        } else if (oldSession.method === 'sms') {
          await smsService.sendOTPSMS(oldSession.contact, newSession.otp, fullName);
        }
      } catch (sendError) {
        logger.error('Erreur renvoi OTP:', sendError);
        await otpService.db.collection('otpSessions').doc(newSession.sessionId).delete();
        throw new AppError('Erreur lors du renvoi du code', 500, 'RESEND_ERROR');
      }

      // Marquer l'ancienne session comme remplacée
      await oldSessionRef.update({ status: 'resended', replacedBy: newSession.sessionId });

      const exposeDevOtp = canExposeOtp();

      logger.info(`OTP renvoyé via ${oldSession.method}`);

      res.status(200).json({
        success: true,
        message: `Nouveau code envoyé par ${oldSession.method === 'email' ? 'email' : 'SMS'}`,
        data: {
          sessionId: newSession.sessionId,
          method: newSession.method,
          contact: newSession.contact,
          expiresAt: newSession.expiresAt,
          // En développement uniquement
          ...(exposeDevOtp && { otp: newSession.otp, _note: 'OTP visible car EXPOSE_DEV_OTP=true en développement' }),
        },
      });
    } catch (error) {
      next(error);
    }
  }

  /**
   * Récupère le statut d'une session de vérification
   * GET /api/verification/status/:sessionId
   */
  async getStatus(req, res, next) {
    try {
      const { sessionId } = req.params;

      if (!sessionId) {
        throw new AppError('Paramètre manquant: sessionId', 400, 'MISSING_PARAMS');
      }

      await otpService.assertSessionOwner(sessionId, req.user.uid);

      const status = await otpService.getSessionStatus(sessionId);

      res.status(200).json({
        success: true,
        data: status,
      });
    } catch (error) {
      next(error);
    }
  }

  /**
   * Vérifie si un utilisateur a vérifié son email/téléphone
   * GET /api/verification/user/:userId/status
   */
  async getUserVerificationStatus(req, res, next) {
    try {
      const { userId } = req.params;

      if (!userId) {
        throw new AppError('Paramètre manquant: userId', 400, 'MISSING_PARAMS');
      }

      const userDoc = await otpService.db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
      }

      const userData = userDoc.data();

      res.status(200).json({
        success: true,
        data: {
          userId,
          emailVerified: userData.emailVerified || false,
          phoneVerified: userData.phoneVerified || false,
          verificationStatus: userData.verificationStatus || 'pending',
          email: userData.email ? otpService.maskContact(userData.email, 'email') : null,
          phoneNumber: userData.phoneNumber ? otpService.maskContact(userData.phoneNumber, 'sms') : null,
        },
      });
    } catch (error) {
      next(error);
    }
  }

  /**
   * Nettoie les sessions OTP expirées (endpoint admin)
   * POST /api/verification/cleanup
   */
  async cleanupSessions(req, res, next) {
    try {
      const count = await otpService.cleanupExpiredSessions();

      res.status(200).json({
        success: true,
        message: `${count} sessions nettoyées`,
        data: { cleanedCount: count },
      });
    } catch (error) {
      next(error);
    }
  }

  /**
   * Vérifie la configuration des services
   * GET /api/verification/config
   */
  async getConfig(req, res, next) {
    try {
      const emailConnected = await emailService.verifyConnection();
      const smsAccount = await smsService.getAccountInfo();

      res.status(200).json({
        success: true,
        data: {
          email: {
            configured: emailConnected,
            from: emailService.fromEmail,
            provider: process.env.EMAIL_PROVIDER || 'smtp',
          },
          sms: {
            configured: smsAccount.status !== 'not_configured',
            provider: smsAccount.provider || process.env.SMS_PROVIDER || 'twilio',
            status: smsAccount.status,
            ...(smsAccount.balance && { balance: smsAccount.balance }),
            ...(smsAccount.currency && { currency: smsAccount.currency }),
          },
          otp: {
            expiryMinutes: otpService.OTP_EXPIRY_MINUTES,
            maxAttempts: otpService.MAX_ATTEMPTS,
            codeLength: otpService.OTP_LENGTH,
          },
        },
      });
    } catch (error) {
      next(error);
    }
  }
}

module.exports = new VerificationController();
