const express = require('express');
const router = express.Router();
const aiController = require('../controllers/ai.controller');
const { authenticateUser } = require('../middleware/auth');
const { AppError } = require('../middleware/errorHandler');
const { requirePremium } = require('../middleware/premiumAuthorization');
const multer = require('multer');
const { body, validationResult } = require('express-validator');

const MAX_TRANSACTIONS = 200;
const MAX_OBJECT_BYTES = 32 * 1024;
const MAX_OBJECT_KEYS = 50;
const MAX_RECEIPT_BYTES = 5 * 1024 * 1024;
const MAX_IDENTITY_FIELDS = ['uid', 'userId'];

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: MAX_RECEIPT_BYTES, files: 1, fields: 5 },
});

function isPlainObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function isBoundedObject(value) {
  return isPlainObject(value)
    && Object.keys(value).length <= MAX_OBJECT_KEYS
    && Buffer.byteLength(JSON.stringify(value), 'utf8') <= MAX_OBJECT_BYTES;
}

function hasMatchingIdentity(value, uid) {
  if (!isPlainObject(value)) return true;
  return MAX_IDENTITY_FIELDS.every((field) => value[field] === undefined || value[field] === uid);
}
// Analyse ESG
router.post(
  '/esg',
  authenticateUser,
  requirePremium,
  aiController.validateESGAnalysis(),
  aiController.analyzeESG
);

// Analyse budgétaire
router.post(
  '/budget',
  authenticateUser,
  requirePremium,
  aiController.validateBudgetAnalysis(),
  aiController.analyzeBudget
);

function validateAiPayload(kind) {
  const secondField = kind === 'esg' ? 'userProfile' : 'budget';
  return [
    body('transactions')
      .isArray({ max: MAX_TRANSACTIONS })
      .withMessage(`transactions doit contenir au maximum ${MAX_TRANSACTIONS} éléments`)
      .bail()
      .custom((transactions, { req }) => {
        if (!transactions.every((item) => isBoundedObject(item) && hasMatchingIdentity(item, req.user?.uid))) {
          throw new Error('Chaque transaction doit être un objet borné et appartenir à l’utilisateur authentifié');
        }
        return true;
      }),
    body(secondField)
      .custom((value, { req }) => {
        if (!isBoundedObject(value)) throw new Error(`${secondField} doit être un objet borné`);
        if (!hasMatchingIdentity(value, req.user?.uid)) throw new Error(`${secondField} ne correspond pas à l’utilisateur authentifié`);
        return true;
      }),
    (req, res, next) => {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return next(new AppError('Données IA invalides', 400, 'AI_VALIDATION_ERROR'));
      }
      next();
    },
  ];
}

function detectImageMime(buffer) {
  if (!Buffer.isBuffer(buffer)) return null;
  if (buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) return 'image/jpeg';
  if (buffer.length >= 8 && buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return 'image/png';
  if (buffer.length >= 6 && (buffer.toString('ascii', 0, 6) === 'GIF87a' || buffer.toString('ascii', 0, 6) === 'GIF89a')) return 'image/gif';
  if (buffer.length >= 12 && buffer.toString('ascii', 0, 4) === 'RIFF' && buffer.toString('ascii', 8, 12) === 'WEBP') return 'image/webp';
  return null;
}

function handleReceiptUpload(req, res, next) {
  upload.single('image')(req, res, (error) => {
    if (error instanceof multer.MulterError) {
      const tooLarge = error.code === 'LIMIT_FILE_SIZE';
      return next(new AppError(
        tooLarge ? 'Image trop volumineuse (maximum 5 Mio)' : 'Requête de fichier invalide',
        tooLarge ? 413 : 400,
        tooLarge ? 'AI_IMAGE_TOO_LARGE' : 'AI_UPLOAD_INVALID',
      ));
    }
    if (error) return next(new AppError('Fichier image invalide', 400, 'AI_UPLOAD_INVALID'));
    if (!req.file) return next(new AppError('Aucune image fournie', 400, 'AI_IMAGE_REQUIRED'));

    const detectedMime = detectImageMime(req.file.buffer);
    if (!detectedMime) return next(new AppError('Format d’image non pris en charge ou signature invalide', 415, 'AI_IMAGE_TYPE_INVALID'));
    req.file.detectedMime = detectedMime;
    next();
  });
}

router.post('/esg', authenticateUser, ...validateAiPayload('esg'), aiController.analyzeESG);
router.post('/budget', authenticateUser, ...validateAiPayload('budget'), aiController.analyzeBudget);
router.post('/receipt', authenticateUser, handleReceiptUpload, aiController.analyzeReceipt);

module.exports = router;
module.exports.detectImageMime = detectImageMime;
module.exports.validateAiPayload = validateAiPayload;
module.exports.handleReceiptUpload = handleReceiptUpload;
