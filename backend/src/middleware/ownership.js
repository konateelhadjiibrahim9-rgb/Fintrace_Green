const { AppError } = require('./errorHandler');
const { ADMIN_ROLES, normalizeRole } = require('./adminAuthorization');

/**
 * Contrôles de propriété des ressources.
 *
 * À placer APRÈS `authenticateUser` : ils comparent l'identité authentifiée
 * (`req.user.uid`, issue du jeton vérifié) à l'identifiant visé par la route.
 * Un identifiant fourni par le client n'est jamais une preuve d'identité.
 */

function targetOf(req, paramName) {
  return req.params ? req.params[paramName] : undefined;
}

function ensureAuthenticated(req) {
  return req.user && typeof req.user.uid === 'string' && req.user.uid.length > 0;
}

/** Seul le propriétaire de la ressource peut y accéder (même pour un admin). */
function requireSelf(paramName = 'userId') {
  return (req, res, next) => {
    if (!ensureAuthenticated(req)) {
      return next(new AppError('Authentification requise', 401, 'AUTH_REQUIRED'));
    }
    if (targetOf(req, paramName) !== req.user.uid) {
      return next(new AppError('Accès refusé à cette ressource', 403, 'FORBIDDEN_RESOURCE'));
    }
    return next();
  };
}

/** Le propriétaire ou un administrateur actif peut accéder à la ressource. */
function requireSelfOrAdmin(paramName = 'userId') {
  return (req, res, next) => {
    if (!ensureAuthenticated(req)) {
      return next(new AppError('Authentification requise', 401, 'AUTH_REQUIRED'));
    }
    if (targetOf(req, paramName) === req.user.uid || req.user.isAdmin === true) {
      return next();
    }
    return next(new AppError('Accès refusé à cette ressource', 403, 'FORBIDDEN_RESOURCE'));
  };
}

/** Vrai si le profil Firestore cible est un compte administrateur. */
function isAdminProfile(profile) {
  return ADMIN_ROLES.has(normalizeRole(profile && profile.role)) || (profile && profile.isAdmin === true);
}

/**
 * Seul un super administrateur peut agir sur un compte administrateur
 * (modifier, suspendre, supprimer). Un admin simple ne peut pas toucher
 * à un autre admin ni à un super admin.
 */
function assertCanManageTarget(actor, targetProfile) {
  if (isAdminProfile(targetProfile) && !(actor && actor.isSuperAdmin === true)) {
    throw new AppError(
      'Seul un super administrateur peut gérer un compte administrateur.',
      403,
      'SUPERADMIN_REQUIRED',
    );
  }
}

module.exports = {
  requireSelf,
  requireSelfOrAdmin,
  isAdminProfile,
  assertCanManageTarget,
};
