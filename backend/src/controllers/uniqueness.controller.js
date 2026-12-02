/**
 * Contrôleur pour la vérification d'unicité des emails et numéros de téléphone
 * Permet la validation en temps réel côté frontend
 */

const UniquenessService = require('../services/uniqueness.service');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

let uniquenessService = null;

function getUniquenessService() {
  if (!uniquenessService) {
    uniquenessService = new UniquenessService();
  }
  return uniquenessService;
}

class UniquenessController {
  /**
   * GET /api/uniqueness/check-email
   * Vérifie si un email est déjà utilisé
   */
  async checkEmail(req, res, next) {
    try {
      const { email } = req.query;

      if (!email) {
        throw new AppError('Email est requis', 400, 'MISSING_EMAIL');
      }

      // Validation basique de l'email
      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      if (!emailRegex.test(email)) {
        throw new AppError('Format d\'email invalide', 400, 'INVALID_EMAIL_FORMAT');
      }

      const isTaken = await getUniquenessService().isEmailTaken(email);

      res.status(200).json({
        success: true,
        data: {
          email: email.toLowerCase().trim(),
          isTaken,
          message: isTaken ? 'Cet email est déjà utilisé' : 'Email disponible',
        },
      });
    } catch (error) {
      logger.error('Error in checkEmail controller', error);
      next(error);
    }
  }

  /**
   * GET /api/uniqueness/check-phone
   * Vérifie si un numéro de téléphone est déjà utilisé
   */
  async checkPhone(req, res, next) {
    try {
      const { phoneNumber } = req.query;

      if (!phoneNumber) {
        throw new AppError('Numéro de téléphone est requis', 400, 'MISSING_PHONE');
      }

      // Validation basique du numéro (au moins 10 chiffres)
      const normalizedPhone = phoneNumber.replace(/[\s\-\(\)]/g, '');
      if (normalizedPhone.length < 10 || !/^\d+$/.test(normalizedPhone)) {
        throw new AppError('Format de numéro de téléphone invalide', 400, 'INVALID_PHONE_FORMAT');
      }

      const isTaken = await getUniquenessService().isPhoneTaken(phoneNumber);

      res.status(200).json({
        success: true,
        data: {
          phoneNumber: normalizedPhone,
          isTaken,
          message: isTaken ? 'Ce numéro de téléphone est déjà utilisé' : 'Numéro disponible',
        },
      });
    } catch (error) {
      logger.error('Error in checkPhone controller', error);
      next(error);
    }
  }

  /**
   * POST /api/uniqueness/check-both
   * Vérifie simultanément email et téléphone
   */
  async checkBoth(req, res, next) {
    try {
      const { email, phoneNumber } = req.body;

      if (!email && !phoneNumber) {
        throw new AppError(
          'Au moins un champ (email ou phoneNumber) est requis',
          400,
          'MISSING_FIELDS'
        );
      }

      const results = await getUniquenessService().checkUniqueness({
        email,
        phoneNumber,
      });

      res.status(200).json({
        success: true,
        data: results,
      });
    } catch (error) {
      logger.error('Error in checkBoth controller', error);
      next(error);
    }
  }

  /**
   * POST /api/uniqueness/update-email
   * Met à jour l'email d'un utilisateur (avec vérification d'unicité)
   */
  async updateEmail(req, res, next) {
    try {
      const { oldEmail, newEmail } = req.body;
      // SÉCURITÉ: l'identité vient du jeton vérifié, jamais du corps de la requête.
      const userId = req.user.uid;
      if (req.body.userId && req.body.userId !== userId) {
        throw new AppError('Accès refusé à cette ressource', 403, 'FORBIDDEN_RESOURCE');
      }

      if (!oldEmail || !newEmail) {
        throw new AppError(
          'oldEmail et newEmail sont requis',
          400,
          'MISSING_FIELDS'
        );
      }

      await getUniquenessService().updateEmail(oldEmail, newEmail, userId);

      res.status(200).json({
        success: true,
        message: 'Email mis à jour avec succès',
      });
    } catch (error) {
      logger.error('Error in updateEmail controller', error);
      next(error);
    }
  }

  /**
   * POST /api/uniqueness/update-phone
   * Met à jour le numéro de téléphone d'un utilisateur
   */
  async updatePhone(req, res, next) {
    try {
      const { oldPhone, newPhone } = req.body;
      // SÉCURITÉ: l'identité vient du jeton vérifié, jamais du corps de la requête.
      const userId = req.user.uid;
      if (req.body.userId && req.body.userId !== userId) {
        throw new AppError('Accès refusé à cette ressource', 403, 'FORBIDDEN_RESOURCE');
      }

      if (!oldPhone || !newPhone) {
        throw new AppError(
          'oldPhone et newPhone sont requis',
          400,
          'MISSING_FIELDS'
        );
      }

      await getUniquenessService().updatePhone(oldPhone, newPhone, userId);

      res.status(200).json({
        success: true,
        message: 'Numéro de téléphone mis à jour avec succès',
      });
    } catch (error) {
      logger.error('Error in updatePhone controller', error);
      next(error);
    }
  }
}

module.exports = new UniquenessController();
