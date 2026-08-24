const jwt = require('jsonwebtoken');
const { getAuth, getDb } = require('../config/firebase');
const { AppError } = require('./errorHandler');
const logger = require('../utils/logger');

async function authenticateUser(req, res, next) {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppError('Token d\'authentification requis', 401, 'AUTH_REQUIRED');
    }

    const token = authHeader.split(' ')[1];

    // Try JWT first (for legacy admin tokens), then Firebase token (for Firebase Auth)
    try {
      const jwtSecret = process.env.JWT_SECRET;
      if (!jwtSecret) {
        throw new Error('JWT_SECRET is not configured');
      }
      const decoded = jwt.verify(token, jwtSecret);
      logger.info(`[authenticateUser] JWT validé - UID: ${decoded.uid}, role: ${decoded.role}`);
      req.user = {
        uid: decoded.uid,
        email: decoded.email,
        role: decoded.role || 'user',
        isAdmin: decoded.role === 'admin' || decoded.role === 'superadmin' || decoded.role === 'super_admin',
      };
      return next();
    } catch (jwtError) {
      logger.debug(`[authenticateUser] JWT non utilisé ou invalide, tentative Firebase Auth...`);
      // Not a JWT token, try Firebase
    }

    // Verify Firebase Auth token
    logger.debug(`[authenticateUser] Tentative vérification Firebase token...`);
    const decodedFirebase = await getAuth().verifyIdToken(token);
    const uid = decodedFirebase.uid;
    const email = decodedFirebase.email;
    logger.info(`[authenticateUser] Firebase token validé - UID: ${uid}`);

    // Fetch user role from Firestore to determine if admin
    let role = 'user';
    let isAdmin = false;
    
    try {
      const db = getDb();
      const userDoc = await db.collection('users').doc(uid).get();
      
      if (userDoc.exists) {
        const userData = userDoc.data();
        role = userData.role || 'user';
        isAdmin = ['admin', 'superadmin', 'super_admin'].includes(role);
      }
    } catch (firestoreError) {
      logger.warn(`[authenticateUser] Failed to fetch user role from Firestore: ${firestoreError.message}`);
      // Continue with default role 'user'
    }

    req.user = {
      uid,
      email,
      role,
      isAdmin,
    };
    
    logger.info(`[authenticateUser] Firebase token validé - UID: ${uid}, role: ${role}, isAdmin: ${isAdmin}`);
    next();
  } catch (error) {
    console.error('ERREUR DANS AUTHENTICATE USER:', error);
    console.error('Stack trace:', error.stack);
    logger.error('Authentication failed:', error.message);
    if (error instanceof AppError) return next(error);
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
