const { AppError } = require('../middleware/errorHandler');

const BUSINESS_ROLES = Object.freeze(['owner', 'admin', 'manager', 'member', 'viewer']);
const MEMBER_ROLES = Object.freeze(['admin', 'manager', 'member', 'viewer']);
const BUSINESS_ROLE_PERMISSIONS = Object.freeze({
  owner: ['read', 'cashbox:manage', 'journal:write', 'obligations:manage'],
  admin: ['read', 'cashbox:manage', 'journal:write', 'obligations:manage'],
  manager: ['read', 'cashbox:manage', 'journal:write', 'obligations:manage'],
  member: ['read', 'journal:write'],
  viewer: ['read'],
});
const BUSINESS_NAME_MAX_LENGTH = 120;
const LEGAL_NAME_MAX_LENGTH = 160;

function validateBusinessInput(input = {}) {
  const name = typeof input.name === 'string' ? input.name.trim() : '';
  const legalName = input.legalName == null
    ? null
    : (typeof input.legalName === 'string' ? input.legalName.trim() : '');
  const businessType = input.businessType == null
    ? 'merchant'
    : (typeof input.businessType === 'string' ? input.businessType.trim() : '');

  if (name.length < 2 || name.length > BUSINESS_NAME_MAX_LENGTH) {
    throw new AppError(`Le nom de l'entreprise doit contenir entre 2 et ${BUSINESS_NAME_MAX_LENGTH} caractères.`, 400, 'INVALID_BUSINESS_NAME');
  }
  if (legalName !== null && (!legalName || legalName.length > LEGAL_NAME_MAX_LENGTH)) {
    throw new AppError(`La raison sociale doit contenir au maximum ${LEGAL_NAME_MAX_LENGTH} caractères.`, 400, 'INVALID_LEGAL_NAME');
  }
  if (!['merchant', 'company', 'association', 'other'].includes(businessType)) {
    throw new AppError('Type d’entreprise invalide.', 400, 'INVALID_BUSINESS_TYPE');
  }
  if (input.currency !== undefined && input.currency !== 'XOF') {
    throw new AppError('La devise initiale doit être XOF.', 400, 'INVALID_BUSINESS_CURRENCY');
  }
  return { name, legalName, businessType, currency: 'XOF' };
}

function validateMemberInput(input = {}) {
  const email = typeof input.email === 'string' ? input.email.trim().toLowerCase() : '';
  const role = typeof input.role === 'string' ? input.role.trim().toLowerCase() : '';
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) {
    throw new AppError('Adresse e-mail membre invalide.', 400, 'INVALID_MEMBER_EMAIL');
  }
  if (!MEMBER_ROLES.includes(role)) {
    throw new AppError('Rôle membre invalide.', 400, 'INVALID_MEMBER_ROLE');
  }
  return { email, role };
}

function assertBusinessRole(role) {
  if (!BUSINESS_ROLES.includes(role)) {
    throw new AppError('Rôle entreprise invalide.', 403, 'INVALID_BUSINESS_ROLE');
  }
}

function assertCanManageMembers(actorRole) {
  if (actorRole !== 'owner') {
    throw new AppError('Seul le propriétaire peut gérer les membres.', 403, 'BUSINESS_OWNER_REQUIRED');
  }
}

function assertCanUseBusiness(member) {
  if (!member || member.status !== 'active') {
    throw new AppError('Accès à cette entreprise refusé.', 403, 'BUSINESS_ACCESS_DENIED');
  }
  assertBusinessRole(member.role);
}

function assertBusinessPermission(member, permission) {
  assertCanUseBusiness(member);
  if (!BUSINESS_ROLE_PERMISSIONS[member.role].includes(permission)) {
    throw new AppError('Votre rôle ne permet pas cette opération.', 403, 'BUSINESS_PERMISSION_DENIED');
  }
}

module.exports = {
  BUSINESS_ROLES,
  MEMBER_ROLES,
  BUSINESS_ROLE_PERMISSIONS,
  validateBusinessInput,
  validateMemberInput,
  assertBusinessRole,
  assertCanManageMembers,
  assertCanUseBusiness,
  assertBusinessPermission,
};
