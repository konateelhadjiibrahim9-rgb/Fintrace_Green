const { resolveAuthorization, normalizeRole } = require('./adminAuthorization');
const { requireAdmin, requireSuperAdmin } = require('./auth');

describe('admin authorization', () => {
  test('a standard active user is never an administrator', () => {
    expect(resolveAuthorization({ role: 'user', status: 'active' })).toEqual({
      role: 'user', isActive: true, isAdmin: false, isSuperAdmin: false,
    });
  });

  test('admin and superAdmin role variants are normalized server-side', () => {
    expect(resolveAuthorization({ role: 'admin' }).isAdmin).toBe(true);
    const superAdmin = resolveAuthorization({ role: 'superAdmin' });
    expect(superAdmin).toMatchObject({ role: 'superadmin', isAdmin: true, isSuperAdmin: true });
    expect(normalizeRole(' SUPER_ADMIN ')).toBe('super_admin');
  });

  test('a suspended administrator loses every administrative privilege', () => {
    expect(resolveAuthorization({ role: 'admin', status: 'suspended' })).toMatchObject({
      isActive: false, isAdmin: false, isSuperAdmin: false,
    });
    expect(resolveAuthorization({ role: 'superadmin', isActive: false })).toMatchObject({
      isActive: false, isAdmin: false, isSuperAdmin: false,
    });
  });

  test('the analytics middleware rejects a normal or suspended account', () => {
    const rejected = [];
    const next = (error) => rejected.push(error);
    requireAdmin({ user: resolveAuthorization({ role: 'user' }) }, {}, next);
    requireSuperAdmin({ user: resolveAuthorization({ role: 'admin', status: 'suspended' }) }, {}, next);

    expect(rejected.map((error) => error.code)).toEqual([
      'ADMIN_REQUIRED',
      'SUPERADMIN_REQUIRED',
    ]);
    expect(rejected.every((error) => error.statusCode === 403)).toBe(true);
  });
});
