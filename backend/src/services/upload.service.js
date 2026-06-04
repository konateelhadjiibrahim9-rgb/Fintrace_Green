const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

/**
 * Service de gestion des uploads et validation des images
 */
class UploadService {
  constructor() {
    // Tailles max en bytes
    this.MAX_FILE_SIZE = 5 * 1024 * 1024; // 5MB
    this.MAX_DIMENSION = 2048; // pixels
    this.MIN_DIMENSION = 100; // pixels
    
    // Types MIME autorisés
    this.ALLOWED_TYPES = [
      'image/jpeg',
      'image/jpg',
      'image/png',
      'image/webp'
    ];
  }

  /**
   * Valide une image base64
   * @param {string} base64Image - Image en base64
   * @returns {Object} - Résultat de validation
   */
  validateImage(base64Image) {
    try {
      if (!base64Image) {
        throw new AppError('Aucune image fournie', 400, 'NO_IMAGE');
      }

      // Vérifier le format base64
      const matches = base64Image.match(/^data:image\/([A-Za-z-+/]+);base64,(.+)$/);
      if (!matches) {
        throw new AppError(
          'Format d\'image invalide. Utilisez JPEG, PNG ou WebP',
          400,
          'INVALID_FORMAT'
        );
      }

      const mimeType = `image/${matches[1]}`;
      const base64Data = matches[2];

      // Vérifier le type MIME
      if (!this.ALLOWED_TYPES.includes(mimeType)) {
        throw new AppError(
          `Type d'image non supporté. Types acceptés: ${this.ALLOWED_TYPES.join(', ')}`,
          400,
          'INVALID_TYPE'
        );
      }

      // Vérifier la taille
      const buffer = Buffer.from(base64Data, 'base64');
      const fileSize = buffer.length;

      if (fileSize > this.MAX_FILE_SIZE) {
        throw new AppError(
          `Image trop volumineuse. Maximum: ${this.MAX_FILE_SIZE / 1024 / 1024}MB`,
          400,
          'FILE_TOO_LARGE'
        );
      }

      if (fileSize < 1024) {
        throw new AppError(
          'Image trop petite. Minimum: 1KB',
          400,
          'FILE_TOO_SMALL'
        );
      }

      // Calculer les dimensions approximatives pour JPEG/PNG
      let dimensions = null;
      if (mimeType === 'image/jpeg' || mimeType === 'image/jpg') {
        dimensions = this.getJpegDimensions(buffer);
      } else if (mimeType === 'image/png') {
        dimensions = this.getPngDimensions(buffer);
      }

      if (dimensions) {
        if (dimensions.width > this.MAX_DIMENSION || dimensions.height > this.MAX_DIMENSION) {
          throw new AppError(
            `Dimensions trop grandes. Maximum: ${this.MAX_DIMENSION}x${this.MAX_DIMENSION}px`,
            400,
            'DIMENSIONS_TOO_LARGE'
          );
        }

        if (dimensions.width < this.MIN_DIMENSION || dimensions.height < this.MIN_DIMENSION) {
          throw new AppError(
            `Dimensions trop petites. Minimum: ${this.MIN_DIMENSION}x${this.MIN_DIMENSION}px`,
            400,
            'DIMENSIONS_TOO_SMALL'
          );
        }

        // Vérifier le ratio (pas trop étiré)
        const ratio = dimensions.width / dimensions.height;
        if (ratio > 3 || ratio < 0.33) {
          throw new AppError(
            'Ratio d\'image invalide. Utilisez une image carrée ou rectangulaire standard',
            400,
            'INVALID_RATIO'
          );
        }
      }

      // Détection de contenu inapproprié (simulation - à remplacer par un vrai service)
      const contentValidation = this.validateContent(buffer);

      logger.info(`Image validée: ${mimeType}, ${fileSize} bytes`);

      return {
        valid: true,
        mimeType,
        fileSize,
        dimensions,
        contentSafe: contentValidation.safe,
        base64Data
      };

    } catch (error) {
      logger.error('Erreur validation image:', error.message);
      throw error;
    }
  }

  /**
   * Obtient les dimensions d'une image JPEG
   */
  getJpegDimensions(buffer) {
    try {
      let offset = 2;
      while (offset < buffer.length) {
        if (buffer[offset] !== 0xFF) break;
        
        const marker = buffer[offset + 1];
        if (marker === 0xD9) break; // EOI
        if (marker === 0xD8) { // SOI
          offset += 2;
          continue;
        }

        const length = buffer.readUInt16BE(offset + 2);
        
        if (marker >= 0xC0 && marker <= 0xCF && marker !== 0xC4 && marker !== 0xC8 && marker !== 0xCC) {
          return {
            height: buffer.readUInt16BE(offset + 5),
            width: buffer.readUInt16BE(offset + 7)
          };
        }
        
        offset += 2 + length;
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  /**
   * Obtient les dimensions d'une image PNG
   */
  getPngDimensions(buffer) {
    try {
      if (buffer[0] === 0x89 && buffer[1] === 0x50) {
        return {
          width: buffer.readUInt32BE(16),
          height: buffer.readUInt32BE(20)
        };
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  /**
   * Validation de contenu (simulation)
   * À remplacer par un service comme AWS Rekognition ou Google Vision
   */
  validateContent(buffer) {
    // Simulation - dans la vraie implémentation, appeler un API de détection
    return {
      safe: true,
      confidence: 0.95,
      labels: ['person', 'portrait'],
      moderation: {
        adult: false,
        violence: false,
        spoof: false
      }
    };
  }

  /**
   * Optimise une image (compression)
   * @param {string} base64Data - Données base64
   * @param {string} mimeType - Type MIME
   * @param {number} quality - Qualité (0-100)
   * @returns {Object} - Image optimisée
   */
  async optimizeImage(base64Data, mimeType, quality = 85) {
    // Pour une vraie optimisation, utilisez sharp ou jimp
    // Ici on retourne l'image telle quelle avec des métadonnées
    const buffer = Buffer.from(base64Data, 'base64');
    
    return {
      optimized: true,
      originalSize: buffer.length,
      // Note: L'optimisation réelle nécessite une librairie comme sharp
      optimizedSize: buffer.length,
      savings: 0,
      mimeType,
      quality
    };
  }

  /**
   * Génère une miniature
   */
  async generateThumbnail(base64Data, width = 200, height = 200) {
    // Simulation - nécessite sharp ou jimp pour la vraie implémentation
    return {
      thumbnail: base64Data,
      width,
      height,
      generated: true
    };
  }

  /**
   * Vérifie si une image est un visage (validation basique)
   * Pour une vraie détection faciale, utilisez face-api.js ou AWS Rekognition
   */
  validateProfilePicture(base64Image) {
    const validation = this.validateImage(base64Image);
    
    if (!validation.valid) {
      return validation;
    }

    // Validation supplémentaire pour les photos de profil
    if (validation.dimensions) {
      // Photo de profil idéale: carrée ou légèrement rectangulaire
      const ratio = validation.dimensions.width / validation.dimensions.height;
      
      if (ratio < 0.8 || ratio > 1.2) {
        logger.warn('Photo de profil non carrée, ratio:', ratio);
        // C'est un warning, pas une erreur
      }
    }

    return {
      ...validation,
      isProfilePicture: true,
      recommendations: [
        'Utilisez une photo carrée pour un meilleur rendu',
        'Le visage devrait être centré et bien visible',
        'Évitez les photos de groupe'
      ]
    };
  }
}

module.exports = new UploadService();
