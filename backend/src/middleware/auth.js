const jwt = require('jsonwebtoken');
const { getAuth } = require('../config/firebase');
const { AppError } = require('./errorHandler');
const logger = require('../utils/logger');

async function authenticateUser(req, res, next) {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppError('Token d\'authentification requis', 401, 'AUTH_REQUIRED');
    }

    const token = authHeader.split(' ')[1];

    // Try JWT first (for admin), then Firebase token (for mobile users)
    try {
      const jwtSecret = process.env.JWT_SECRET || 'fintrace-dev-secret-key-change-in-production-2026';
      const decoded = jwt.verify(token, jwtSecret);
      logger.info(`[authenticateUser] JWT validé - UID: ${decoded.uid}, role: ${decoded.role}, email: ${decoded.email}`);
      req.user = {
        uid: decoded.uid,
        email: decoded.email,
        role: decoded.role || 'user',
        isAdmin: decoded.role === 'admin' || decoded.role === 'superadmin' || decoded.role === 'super_admin',
      };
      return next();
    } catch (jwtError) {
      logger.warn(`[authenticateUser] JWT invalide, tentative Firebase Auth...`);
      // Not a JWT token, try Firebase
    }

    const decodedFirebase = await getAuth().verifyIdToken(token);
    req.user = {
      uid: decodedFirebase.uid,
      email: decodedFirebase.email,
      role: 'user',
      isAdmin: false,
    };
    next();
  } catch (error) {
    if (error instanceof AppError) return next(error);
    logger.warn('Authentication failed:', error.message);
    next(new AppError('Token invalide ou expiré', 401, 'INVALID_TOKEN'));
  }
}

function requireAdmin(req, res, next) {
  if (!req.user || !req.user.isAdmin) {
    return next(new AppError('Accès réservé aux administrateurs', 403, 'ADMIN_REQUIRED'));
  }
  next();
}

function requireSuperAdmin(req, res, next) {
  if (!req.user || (req.user.role !== 'superadmin' && req.user.role !== 'super_admin')) {
    return next(new AppError('Accès réservé au super administrateur', 403, 'SUPERADMIN_REQUIRED'));
  }
  next();
}

module.exports = { 
  authenticateUser, 
  requireAdmin, 
  requireSuperAdmin,
  authMiddleware: authenticateUser,
  adminMiddleware: requireAdmin,
};
