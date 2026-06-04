const { getDb } = require('../config/firebase');
const logger = require('../utils/logger');
const { AppError } = require('./errorHandler');

/**
 * Middleware pour vérifier si l'utilisateur a complété la vérification
 * Bloque l'accès si email ou téléphone non vérifiés
 */
class VerificationMiddleware {
  /**
   * Vérifie que l'utilisateur a un email et téléphone vérifiés
   * Minimum requis pour accéder à l'application
   */
  async requireVerified(req, res, next) {
    try {
      const userId = req.user?.uid || req.params.userId;

      if (!userId) {
        return next(new AppError('Authentification requise', 401, 'UNAUTHORIZED'));
      }

      const db = getDb();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        return next(new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND'));
      }

      const userData = userDoc.data();

      // Vérifier les éléments obligatoires
      const checks = {
        emailVerified: userData.emailVerified || false,
        phoneVerified: userData.phoneVerified || false,
        hasProfilePicture: !!(userData.profileImage || userData.profilePhoto || userData.photoURL)
      };

      // Minimum requis: email ET téléphone vérifiés
      if (!checks.emailVerified || !checks.phoneVerified) {
        logger.warn(`Accès refusé - Vérification incomplète pour user ${userId}`);
        
        return res.status(403).json({
          success: false,
          error: 'VERIFICATION_REQUIRED',
          message: 'Vérification obligatoire requise',
          checks,
          pendingSteps: [
            ...(!checks.emailVerified ? ['verify_email'] : []),
            ...(!checks.phoneVerified ? ['verify_phone'] : []),
            ...(!checks.hasProfilePicture ? ['upload_profile_picture'] : [])
          ],
          nextSteps: [
            { 
              step: 'verify_email', 
              endpoint: `/api/verification/${userId}/send-complete-otp`,
              method: 'POST',
              body: { method: 'email', contact: userData.email }
            },
            { 
              step: 'verify_phone', 
              endpoint: `/api/verification/${userId}/send-complete-otp`,
              method: 'POST', 
              body: { method: 'sms', contact: userData.phoneNumber }
            },
            {
              step: 'upload_profile_picture',
              endpoint: `/api/verification/${userId}/profile-picture`,
              method: 'POST',
              body: { image: 'base64_image_data' }
            }
          ]
        });
      }

      // Ajouter les infos de vérification à la requête
      req.verification = {
        verified: true,
        emailVerified: checks.emailVerified,
        phoneVerified: checks.phoneVerified,
        hasProfilePicture: checks.hasProfilePicture,
        fullyVerified: checks.emailVerified && checks.phoneVerified && checks.hasProfilePicture
      };

      next();

    } catch (error) {
      logger.error('Erreur middleware vérification:', error);
      next(error);
    }
  }

  /**
   * Vérifie que l'utilisateur est complètement vérifié (incluant photo de profil)
   * Pour des actions sensibles comme les transactions
   */
  async requireFullyVerified(req, res, next) {
    try {
      const userId = req.user?.uid || req.params.userId;

      if (!userId) {
        return next(new AppError('Authentification requise', 401, 'UNAUTHORIZED'));
      }

      const db = getDb();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        return next(new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND'));
      }

      const userData = userDoc.data();

      const checks = {
        emailVerified: userData.emailVerified || false,
        phoneVerified: userData.phoneVerified || false,
        hasProfilePicture: !!(userData.profileImage || userData.profilePhoto || userData.photoURL)
      };

      const fullyVerified = checks.emailVerified && checks.phoneVerified && checks.hasProfilePicture;

      if (!fullyVerified) {
        logger.warn(`Accès refusé - Vérification complète requise pour user ${userId}`);
        
        return res.status(403).json({
          success: false,
          error: 'FULL_VERIFICATION_REQUIRED',
          message: 'Vérification complète requise pour cette action',
          checks,
          missing: [
            ...(!checks.emailVerified ? ['email'] : []),
            ...(!checks.phoneVerified ? ['phone'] : []),
            ...(!checks.hasProfilePicture ? ['profile_picture'] : [])
          ]
        });
      }

      req.verification = {
        verified: true,
        fullyVerified: true,
        ...checks
      };

      next();

    } catch (error) {
      logger.error('Erreur middleware vérification complète:', error);
      next(error);
    }
  }

  /**
   * Middleware optionnel - ajoute les infos de vérification sans bloquer
   */
  async attachVerificationStatus(req, res, next) {
    try {
      const userId = req.user?.uid || req.params.userId;

      if (userId) {
        const db = getDb();
        const userDoc = await db.collection('users').doc(userId).get();

        if (userDoc.exists) {
          const userData = userDoc.data();
          req.verification = {
            emailVerified: userData.emailVerified || false,
            phoneVerified: userData.phoneVerified || false,
            hasProfilePicture: !!(userData.profileImage || userData.profilePhoto || userData.photoURL),
            verificationStatus: userData.verificationStatus || 'pending',
            verifiedAt: userData.verifiedAt || null
          };
        }
      }

      next();

    } catch (error) {
      logger.error('Erreur attachement vérification:', error);
      next();
    }
  }
}

module.exports = new VerificationMiddleware();
