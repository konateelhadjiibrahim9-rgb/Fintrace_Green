/**
 * Contrôleur de vérification pour l'ajout de comptes Mobile Money
 * Gère les endpoints API pour l'envoi et la vérification des codes OTP
 */

const mobileMoneyVerificationService = require('../services/mobileMoneyVerification.service');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

class MobileMoneyVerificationController {
  /**
   * POST /api/mobile-money-verification/send-otp
   * Envoie un code OTP pour vérifier l'ajout d'un compte Mobile Money
   */
  async sendOTP(req, res, next) {
    try {
      const { phoneNumber, provider, accountData } = req.body;
      // SÉCURITÉ: l'identité vient du jeton vérifié, jamais du corps de la requête.
      const userId = req.user.uid;
      if (req.body.userId && req.body.userId !== userId) {
        throw new AppError('Accès refusé à cette ressource', 403, 'FORBIDDEN_RESOURCE');
      }

      logger.info('sendOTP request received', {
        userId,
        phoneNumber: phoneNumber ? phoneNumber.replace(/\d(?=\d{4})/g, '*') : null,
        provider,
      });

      // Validation
      if (!userId || !phoneNumber || !provider) {
        logger.error('Missing required fields', { hasUserId: !!userId, hasPhoneNumber: !!phoneNumber, provider });
        throw new AppError(
          'userId, phoneNumber et provider sont requis',
          400,
          'MISSING_REQUIRED_FIELDS'
        );
      }

      // Validation du provider
      const validProviders = ['orangeMoney', 'mtnMobileMoney', 'moovMoney', 'wave'];
      if (!validProviders.includes(provider)) {
        logger.error('Invalid provider', { provider, validProviders });
        throw new AppError(
          'Provider invalide. Valeurs acceptées: ' + validProviders.join(', '),
          400,
          'INVALID_PROVIDER'
        );
      }

      const result = await mobileMoneyVerificationService.createVerificationSession({
        userId,
        phoneNumber,
        provider,
        accountData,
      });

      logger.info('sendOTP success', { sessionId: result.sessionId });

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          sessionId: result.sessionId,
          expiresAt: result.expiresAt,
          phoneNumber: phoneNumber.replace(/\d(?=\d{4})/g, '*'), // Masquer le numéro
          provider,
          ...(result.code && { code: result.code }), // En développement uniquement
        },
      });
    } catch (error) {
      logger.error('Error in sendOTP controller', {
        error: error.message,
        stack: error.stack,
        code: error.code,
        statusCode: error.statusCode,
      });
      next(error);
    }
  }

  /**
   * POST /api/mobile-money-verification/verify-otp
   * Vérifie le code OTP saisi
   */
  async verifyOTP(req, res, next) {
    try {
      const { sessionId, code } = req.body;

      if (!sessionId || !code) {
        throw new AppError(
          'sessionId et code sont requis',
          400,
          'MISSING_REQUIRED_FIELDS'
        );
      }

      // Nettoyer le code (enlever espaces)
      const cleanCode = code.toString().replace(/\s/g, '');

      await mobileMoneyVerificationService.assertSessionOwner(sessionId, req.user.uid);
      const result = await mobileMoneyVerificationService.verifyOTP(sessionId, cleanCode);

      if (result.success) {
        res.status(200).json({
          success: true,
          message: result.message,
          data: result.data,
        });
      } else {
        res.status(400).json({
          success: false,
          message: result.message,
          data: {
            remainingAttempts: result.remainingAttempts,
            expired: result.expired || false,
            maxAttemptsReached: result.maxAttemptsReached || false,
          },
        });
      }
    } catch (error) {
      logger.error('Error in verifyOTP controller', error);
      next(error);
    }
  }

  /**
   * POST /api/mobile-money-verification/resend-otp
   * Renvoie un nouveau code OTP
   */
  async resendOTP(req, res, next) {
    try {
      const { sessionId } = req.body;

      if (!sessionId) {
        throw new AppError('sessionId est requis', 400, 'MISSING_SESSION_ID');
      }

      await mobileMoneyVerificationService.assertSessionOwner(sessionId, req.user.uid);
      const result = await mobileMoneyVerificationService.resendOTP(sessionId);

      if (result.success) {
        res.status(200).json({
          success: true,
          message: result.message,
          data: {
            sessionId,
            expiresAt: result.expiresAt,
            ...(result.code && { code: result.code }),
          },
        });
      } else {
        res.status(400).json({
          success: false,
          message: result.message,
        });
      }
    } catch (error) {
      logger.error('Error in resendOTP controller', error);
      next(error);
    }
  }

  /**
   * GET /api/mobile-money-verification/status/:sessionId
   * Récupère le statut d'une session de vérification
   */
  async getStatus(req, res, next) {
    try {
      const { sessionId } = req.params;

      await mobileMoneyVerificationService.assertSessionOwner(sessionId, req.user.uid);
      const status = await mobileMoneyVerificationService.getSessionStatus(sessionId);

      if (!status.exists) {
        res.status(404).json({
          success: false,
          message: 'Session de vérification introuvable',
        });
        return;
      }

      res.status(200).json({
        success: true,
        data: status,
      });
    } catch (error) {
      logger.error('Error in getStatus controller', error);
      next(error);
    }
  }

  /**
   * POST /api/mobile-money-verification/cleanup
   * Nettoie les sessions expirées (endpoint admin)
   */
  async cleanup(req, res, next) {
    try {
      const count = await mobileMoneyVerificationService.cleanupExpiredSessions();

      res.status(200).json({
        success: true,
        message: `${count} sessions expirées nettoyées`,
        data: { cleanedCount: count },
      });
    } catch (error) {
      logger.error('Error in cleanup controller', error);
      next(error);
    }
  }
}

module.exports = new MobileMoneyVerificationController();
