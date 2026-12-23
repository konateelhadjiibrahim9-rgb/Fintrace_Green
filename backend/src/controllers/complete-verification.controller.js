const otpService = require('../services/otp.service');
const { canExposeOtp } = require('../utils/otpSecurity');
const emailService = require('../services/email.service');
const smsService = require('../services/sms.service');
const uploadService = require('../services/upload.service');
const { getDb } = require('../config/firebase');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

/**
 * Contrôleur de vérification complète
 * Gère la validation email, téléphone et image de profil
 */
class CompleteVerificationController {
  /**
   * Vérifie le statut de vérification complet d'un utilisateur
   * GET /api/verification/:userId/complete-status
   */
  async getCompleteVerificationStatus(req, res, next) {
    try {
      const { userId } = req.params;

      if (!userId) {
        throw new AppError('Paramètre manquant: userId', 400, 'MISSING_PARAMS');
      }

      const db = getDb();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
      }

      const userData = userDoc.data();

      // Vérifier tous les éléments de vérification
      const checks = {
        email: {
          verified: userData.emailVerified || false,
          email: userData.email || null,
          required: true
        },
        phone: {
          verified: userData.phoneVerified || false,
          phoneNumber: userData.phoneNumber || null,
          required: true
        },
        profilePicture: {
          hasImage: !!(userData.profileImage || userData.profilePhoto || userData.photoURL),
          imageUrl: userData.profileImage || userData.profilePhoto || userData.photoURL || null,
          required: true
        },
        identity: {
          fullName: userData.fullName || null,
          hasValidName: !!(userData.fullName && userData.fullName.trim().length > 2),
          required: true
        }
      };

      // Calculer le statut global
      const allVerified = Object.values(checks).every(check => 
        !check.required || (check.verified !== undefined ? check.verified : check.hasImage || check.hasValidName)
      );

      const verificationStatus = allVerified ? 'verified' : (userData.verificationStatus || 'pending');

      // Générer les étapes restantes
      const pendingSteps = [];
      if (!checks.email.verified) pendingSteps.push('email');
      if (!checks.phone.verified) pendingSteps.push('phone');
      if (!checks.profilePicture.hasImage) pendingSteps.push('profile_picture');
      if (!checks.identity.hasValidName) pendingSteps.push('identity');

      res.status(200).json({
        success: true,
        data: {
          userId,
          verificationStatus,
          fullyVerified: allVerified,
          checks,
          pendingSteps,
          canAccessApp: checks.email.verified && checks.phone.verified, // Minimum requis
          completedAt: allVerified ? (userData.verifiedAt || null) : null
        }
      });

    } catch (error) {
      next(error);
    }
  }

  /**
   * Upload et validation de l'image de profil
   * POST /api/verification/:userId/profile-picture
   */
  async uploadProfilePicture(req, res, next) {
    try {
      const { userId } = req.params;
      const { image } = req.body;

      if (!userId) {
        throw new AppError('Paramètre manquant: userId', 400, 'MISSING_PARAMS');
      }

      if (!image) {
        throw new AppError('Aucune image fournie', 400, 'NO_IMAGE');
      }

      // Valider l'image
      const validation = uploadService.validateProfilePicture(image);
      
      if (!validation.valid) {
        throw new AppError(validation.error || 'Image invalide', 400, 'INVALID_IMAGE');
      }

      // Optimiser l'image
      const optimized = await uploadService.optimizeImage(
        validation.base64Data, 
        validation.mimeType,
        85
      );

      // Générer une miniature
      const thumbnail = await uploadService.generateThumbnail(validation.base64Data, 200, 200);

      // Mettre à jour l'utilisateur dans Firestore
      const db = getDb();
      const now = new Date();
      
      await db.collection('users').doc(userId).update({
        profileImage: image,
        profileImageThumbnail: thumbnail.thumbnail,
        profileImageMeta: {
          mimeType: validation.mimeType,
          fileSize: validation.fileSize,
          dimensions: validation.dimensions,
          optimized: optimized.optimized,
          uploadedAt: now.toISOString()
        },
        photoUpdatedAt: now.toISOString(),
        updatedAt: now.toISOString()
      });

      logger.info(`Image de profil uploadée pour user: ${userId}`);

      // Vérifier le statut complet après l'upload
      const userDoc = await db.collection('users').doc(userId).get();
      const userData = userDoc.data();
      
      const allVerified = 
        (userData.emailVerified || false) && 
        (userData.phoneVerified || false) &&
        !!userData.profileImage;

      res.status(200).json({
        success: true,
        message: 'Image de profil uploadée avec succès',
        data: {
          userId,
          imageUploaded: true,
          imageMeta: {
            mimeType: validation.mimeType,
            fileSize: validation.fileSize,
            dimensions: validation.dimensions
          },
          recommendations: validation.recommendations,
          verificationStatus: allVerified ? 'verified' : 'pending',
          fullyVerified: allVerified
        }
      });

    } catch (error) {
      logger.error('Erreur upload image de profil:', error);
      next(error);
    }
  }

  /**
   * Envoi OTP pour vérification double (email ET téléphone)
   * POST /api/verification/:userId/send-complete-otp
   */
  async sendCompleteOTP(req, res, next) {
    try {
      const { userId } = req.params;
      const { method, contact, fullName } = req.body;

      if (!userId || !method || !contact) {
        throw new AppError('Paramètres manquants: userId, method, contact', 400, 'MISSING_PARAMS');
      }

      if (!['email', 'sms'].includes(method)) {
        throw new AppError('Méthode invalide. Utilisez "email" ou "sms"', 400, 'INVALID_METHOD');
      }

      const db = getDb();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
      }

      const userData = userDoc.data();

      // Vérifier si déjà vérifié
      if (method === 'email' && userData.emailVerified) {
        return res.status(200).json({
          success: true,
          message: 'Email déjà vérifié',
          alreadyVerified: true
        });
      }

      if (method === 'sms' && userData.phoneVerified) {
        return res.status(200).json({
          success: true,
          message: 'Téléphone déjà vérifié',
          alreadyVerified: true
        });
      }

      // Créer une session OTP
      const session = await otpService.createVerificationSession(userId, method, contact);

      // Envoyer le code
      try {
        if (method === 'email') {
          await emailService.sendOTPEmail(contact, session.otp, fullName || userData.fullName);
        } else if (method === 'sms') {
          if (!smsService.isValidPhoneNumber(contact)) {
            throw new AppError('Numéro de téléphone invalide', 400, 'INVALID_PHONE');
          }
          await smsService.sendOTPSMS(contact, session.otp, fullName || userData.fullName);
        }
      } catch (sendError) {
        logger.error(`Erreur envoi OTP ${method}:`, sendError);
        await db.collection('otpSessions').doc(session.sessionId).delete();
        throw new AppError(
          `Erreur lors de l'envoi du code ${method === 'email' ? 'email' : 'SMS'}`,
          500,
          'SEND_ERROR'
        );
      }

      logger.info(`OTP envoyé via ${method} à ${otpService.maskContact(contact, method)} pour user ${userId}`);

      const exposeDevOtp = canExposeOtp();

      res.status(200).json({
        success: true,
        message: `Code de vérification envoyé par ${method === 'email' ? 'email' : 'SMS'}`,
        data: {
          sessionId: session.sessionId,
          method: session.method,
          contact: session.contact,
          expiresAt: session.expiresAt,
          nextStep: method === 'email' ? 'verify_email' : 'verify_phone',
          ...(exposeDevOtp && { otp: session.otp, _note: 'OTP visible car EXPOSE_DEV_OTP=true en développement' })
        }
      });

    } catch (error) {
      next(error);
    }
  }

  /**
   * Vérification complète en une étape
   * POST /api/verification/:userId/verify-complete
   */
  async verifyComplete(req, res, next) {
    try {
      const { userId } = req.params;
      const { emailCode, phoneCode, emailSessionId, phoneSessionId } = req.body;

      if (!userId) {
        throw new AppError('Paramètre manquant: userId', 400, 'MISSING_PARAMS');
      }

      const db = getDb();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
      }

      const userData = userDoc.data();
      const results = {
        email: { verified: false },
        phone: { verified: false }
      };

      // SÉCURITÉ: les sessions OTP doivent appartenir à l'utilisateur authentifié.
      if (emailSessionId) await otpService.assertSessionOwner(emailSessionId, userId);
      if (phoneSessionId) await otpService.assertSessionOwner(phoneSessionId, userId);

      // Vérifier l'email si un code est fourni
      if (emailCode && emailSessionId) {
        try {
          const emailResult = await otpService.verifyOTP(emailSessionId, emailCode);
          results.email = { 
            verified: emailResult.success,
            message: emailResult.message 
          };
          
          // Envoyer confirmation
          if (emailResult.success) {
            try {
              await emailService.sendVerificationSuccessEmail(
                userData.email,
                userData.fullName || userData.displayName
              );
            } catch (e) {
              logger.error('Erreur envoi confirmation email:', e);
            }
          }
        } catch (error) {
          results.email = { verified: false, error: error.message };
        }
      }

      // Vérifier le téléphone si un code est fourni
      if (phoneCode && phoneSessionId) {
        try {
          const phoneResult = await otpService.verifyOTP(phoneSessionId, phoneCode);
          results.phone = { 
            verified: phoneResult.success,
            message: phoneResult.message 
          };
        } catch (error) {
          results.phone = { verified: false, error: error.message };
        }
      }

      // Vérifier le statut complet
      const userDocUpdated = await db.collection('users').doc(userId).get();
      const userDataUpdated = userDocUpdated.data();

      const fullyVerified = 
        (userDataUpdated.emailVerified || false) && 
        (userDataUpdated.phoneVerified || false) &&
        !!(userDataUpdated.profileImage || userDataUpdated.profilePhoto);

      if (fullyVerified && userDataUpdated.verificationStatus !== 'verified') {
        await db.collection('users').doc(userId).update({
          verificationStatus: 'verified',
          verifiedAt: new Date().toISOString(),
          updatedAt: new Date().toISOString()
        });
      }

      res.status(200).json({
        success: true,
        data: {
          userId,
          results,
          fullyVerified,
          verificationStatus: fullyVerified ? 'verified' : 'pending',
          canAccessApp: (userDataUpdated.emailVerified || false) && (userDataUpdated.phoneVerified || false),
          nextSteps: this.getNextSteps(userDataUpdated, results)
        }
      });

    } catch (error) {
      next(error);
    }
  }

  /**
   * Détermine les prochaines étapes de vérification
   */
  getNextSteps(userData, results) {
    const steps = [];
    
    if (!userData.emailVerified && !results.email?.verified) {
      steps.push({ step: 'verify_email', priority: 'high', message: 'Vérifiez votre adresse email' });
    }
    
    if (!userData.phoneVerified && !results.phone?.verified) {
      steps.push({ step: 'verify_phone', priority: 'high', message: 'Vérifiez votre numéro de téléphone' });
    }
    
    if (!userData.profileImage && !userData.profilePhoto) {
      steps.push({ step: 'upload_picture', priority: 'medium', message: 'Ajoutez une photo de profil' });
    }

    return steps.sort((a, b) => a.priority === 'high' ? -1 : 1);
  }

  /**
   * Skip une étape de vérification (avec limitation)
   * POST /api/verification/:userId/skip/:step
   */
  async skipVerificationStep(req, res, next) {
    try {
      const { userId, step } = req.params;
      const { reason } = req.body;

      if (!userId || !step) {
        throw new AppError('Paramètres manquants', 400, 'MISSING_PARAMS');
      }

      const allowedSkips = ['profile_picture'];
      if (!allowedSkips.includes(step)) {
        throw new AppError(
          `L'étape ${step} ne peut pas être ignorée. Seule la photo de profil est optionnelle pour l'accès à l'application`,
          400,
          'CANNOT_SKIP'
        );
      }

      const db = getDb();
      await db.collection('users').doc(userId).update({
        [`skipped_${step}`]: true,
        [`skipped_${step}_reason`]: reason || 'User skipped',
        [`skipped_${step}_at`]: new Date().toISOString(),
        updatedAt: new Date().toISOString()
      });

      logger.info(`Étape ${step} ignorée pour user: ${userId}`);

      res.status(200).json({
        success: true,
        message: `Étape ${step} ignorée`,
        data: { step, skipped: true }
      });

    } catch (error) {
      next(error);
    }
  }
}

module.exports = new CompleteVerificationController();
