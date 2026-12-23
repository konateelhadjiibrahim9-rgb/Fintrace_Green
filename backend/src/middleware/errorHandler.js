const logger = require('../utils/logger');
const { redact } = require('../utils/redact');

class AppError extends Error {
  constructor(message, statusCode, code) {
    super(message);
    this.statusCode = statusCode;
    this.code = code || 'INTERNAL_ERROR';
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

function errorHandler(err, req, res, next) {
  const statusCode = err.statusCode || 500;
  const message = err.isOperational ? err.message : 'Erreur interne du serveur';
  const isAiRequest = req.path === '/api/ai' || req.path.startsWith('/api/ai/');

  logger.error(`[${req.method}] ${req.path} - ${statusCode}: ${err.message}`, {
    stack: err.stack,
    // SÉCURITÉ: ne jamais journaliser le corps brut (mots de passe, OTP, jetons, images)
    // AI requests may contain financial data under arbitrary field names.
    body: isAiRequest ? '[OMIS: données IA]' : redact(req.body),
    params: redact(req.params),
  });

  res.status(statusCode).json({
    success: false,
    error: {
      code: err.code || 'INTERNAL_ERROR',
      message,
      ...(process.env.NODE_ENV === 'development' && { stack: err.stack }),
    },
  });
}

function notFoundHandler(req, res) {
  res.status(404).json({
    success: false,
    error: {
      code: 'NOT_FOUND',
      message: `Route ${req.method} ${req.path} introuvable`,
    },
  });
}

module.exports = { AppError, errorHandler, notFoundHandler };
