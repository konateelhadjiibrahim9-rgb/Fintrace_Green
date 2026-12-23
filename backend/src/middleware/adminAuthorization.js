const ADMIN_ROLES = new Set(['admin', 'superadmin', 'super_admin']);

function normalizeRole(role) {
  return String(role || 'user').trim().toLowerCase();
}

function resolveAuthorization(profile) {
  const role = normalizeRole(profile?.role);
  const accountActive = Boolean(profile)
    && profile.isActive !== false
    && !['suspended', 'inactive', 'deleted'].includes(String(profile.status || '').toLowerCase());

  return {
    role,
    isActive: accountActive,
    isAdmin: accountActive && ADMIN_ROLES.has(role),
    isSuperAdmin: accountActive && ['superadmin', 'super_admin'].includes(role),
  };
}

module.exports = { ADMIN_ROLES, normalizeRole, resolveAuthorization };
