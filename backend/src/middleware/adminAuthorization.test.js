const { resolveAuthorization, normalizeRole } = require('./adminAuthorization');
const {
  requireAdmin,
  requireSuperAdmin,
  requireSuperAdminForUserPrivileges,
} = require('./auth');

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

  test('a standard admin receives 403 for role/subscription changes, but can update ordinary fields', () => {
    const admin = resolveAuthorization({ role: 'admin' });
    const errors = [];
    const next = (error) => errors.push(error);

    requireSuperAdminForUserPrivileges({ user: admin, body: { role: 'admin' } }, {}, next);
    requireSuperAdminForUserPrivileges({ user: admin, body: { subscription: 'premium' } }, {}, next);
    let ordinaryUpdatePassed = false;
    requireSuperAdminForUserPrivileges(
      { user: admin, body: { status: 'suspended' } },
      {},
      () => { ordinaryUpdatePassed = true; },
    );

    expect(errors.map((error) => [error.statusCode, error.code])).toEqual([
      [403, 'SUPERADMIN_REQUIRED'],
      [403, 'SUPERADMIN_REQUIRED'],
    ]);
    expect(ordinaryUpdatePassed).toBe(true);
  });

  test('a super admin may pass the protected user update gate', () => {
    let passed = false;
    requireSuperAdminForUserPrivileges(
      { user: resolveAuthorization({ role: 'superadmin' }), body: { role: 'admin' } },
      {},
      () => { passed = true; },
    );
    expect(passed).toBe(true);
  });
});
