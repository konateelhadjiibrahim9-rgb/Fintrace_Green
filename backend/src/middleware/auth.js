const jwt = require('jsonwebtoken');
const { getAuth, getDb } = require('../config/firebase');
const { AppError } = require('./errorHandler');
const logger = require('../utils/logger');
const { resolveAuthorization, normalizeRole } = require('./adminAuthorization');

async function loadAuthorization(uid) {
  const db = getDb();
  const userDoc = await db.collection('users').doc(uid).get();
  if (!userDoc.exists) {
    throw new AppError('Profil utilisateur introuvable', 403, 'USER_PROFILE_REQUIRED');
  }

  const authorization = resolveAuthorization(userDoc.data());
  if (!authorization.isActive) {
    throw new AppError('Compte suspendu ou inactif', 403, 'ACCOUNT_INACTIVE');
  }
  return authorization;
}

async function authenticateUser(req, res, next) {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppError('Token d\'authentification requis', 401, 'AUTH_REQUIRED');
    }

    const token = authHeader.split(' ')[1];

    // A token only authenticates an identity. Roles and account status are
    // always loaded server-side from the Firebase profile, including for
    // legacy JWTs, so a stale token cannot retain admin access.
    let decoded;
    try {
      const jwtSecret = process.env.JWT_SECRET;
      if (!jwtSecret) {
        throw new Error('JWT_SECRET is not configured');
      }
      decoded = jwt.verify(token, jwtSecret);
    } catch (jwtError) {
      logger.debug(`[authenticateUser] JWT non utilisé ou invalide, tentative Firebase Auth...`);
      // Not a JWT token, try Firebase
    }

    if (!decoded) {
      logger.debug('[authenticateUser] Tentative vérification Firebase token...');
      decoded = await getAuth().verifyIdToken(token);
    }

    const uid = decoded.uid;
    const authorization = await loadAuthorization(uid);

    req.user = {
      uid,
      email: decoded.email,
      ...authorization,
    };

    logger.info(`[authenticateUser] utilisateur autorisé - UID: ${uid}, role: ${authorization.role}, isAdmin: ${authorization.isAdmin}`);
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
  if (!req.user || !req.user.isSuperAdmin) {
    return next(new AppError('Accès réservé au super administrateur', 403, 'SUPERADMIN_REQUIRED'));
  }
  next();
}

function requireSuperAdminForUserPrivileges(req, res, next) {
  const body = req.body || {};
  const changesPrivileges = ['role', 'subscription'].some((field) =>
    Object.prototype.hasOwnProperty.call(body, field),
  );
  if (!changesPrivileges) return next();
  return requireSuperAdmin(req, res, next);
}

/**
 * Création d'un compte : un admin simple ne peut créer qu'un utilisateur
 * standard (rôle `user`, non admin, sans permissions, abonnement gratuit).
 * Tout champ privilégié exige un super administrateur.
 */
function requireSuperAdminForPrivilegedCreate(req, res, next) {
  const body = req.body || {};
  const privileged =
    (body.role !== undefined && normalizeRole(body.role) !== 'user') ||
    body.isAdmin === true ||
    (Array.isArray(body.permissions) && body.permissions.length > 0) ||
    (body.subscription !== undefined && String(body.subscription).toLowerCase() !== 'free');
  if (!privileged) return next();
  return requireSuperAdmin(req, res, next);
}

module.exports = { 
  authenticateUser, 
  requireAdmin, 
  requireSuperAdmin,
  requireSuperAdminForUserPrivileges,
  requireSuperAdminForPrivilegedCreate,
  authMiddleware: authenticateUser,
  adminMiddleware: requireAdmin,
  loadAuthorization,
};
