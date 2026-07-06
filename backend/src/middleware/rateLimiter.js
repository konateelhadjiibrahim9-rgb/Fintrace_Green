const rateLimit = require('express-rate-limit');

// Disable rate limiting in development
if (process.env.NODE_ENV === 'development') {
  module.exports = { 
    apiLimiter: (req, res, next) => next(),
    authLimiter: (req, res, next) => next()
  };
  return;
}

const apiLimiter = rateLimit({
  windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
  max: parseInt(process.env.RATE_LIMIT_MAX) || 100,
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Trop de requêtes, veuillez réessayer plus tard.',
    },
  },
  standardHeaders: true,
  legacyHeaders: false,
});

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 10,
  message: {
    success: false,
    error: {
      code: 'AUTH_RATE_LIMIT',
      message: 'Trop de tentatives de connexion. Réessayez dans quelques minutes.',
    },
  },
});

module.exports = { apiLimiter, authLimiter };
