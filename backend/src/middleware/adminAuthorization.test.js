jest.mock('../config/firebase', () => ({
  getAuth: jest.fn(),
  getDb: jest.fn(),
}));

const { getAuth } = require('../config/firebase');
const { resolveAuthorization, normalizeRole } = require('./adminAuthorization');
const {
  authenticateUser,
  requireAdmin,
  requireSuperAdmin,
  requireSuperAdminForUserPrivileges,
} = require('./auth');
const authMiddleware = require('./auth');
const adminRouter = require('../routes/admin.routes');
const legacyAdminRouter = require('../routes/adminRoutes');

describe('admin authorization', () => {
  test('legacy and current admin routers share the same authentication gates', () => {
    expect(authMiddleware.authMiddleware).toBe(authenticateUser);
    expect(authMiddleware.adminMiddleware).toBe(requireAdmin);
    const current = adminRouter.stack.filter((layer) => layer.name === 'authenticateUser' || layer.name === 'requireAdmin');
    const legacy = legacyAdminRouter.stack.filter((layer) => layer.name === 'authenticateUser' || layer.name === 'requireAdmin');
    expect(current.map((layer) => layer.name)).toEqual(['authenticateUser', 'requireAdmin']);
    expect(legacy.map((layer) => layer.name)).toEqual(['authenticateUser', 'requireAdmin']);
  });

  test('invalid or expired Firebase tokens fail closed with 401', async () => {
    const { getAuth } = require('../config/firebase');
    const previousSecret = process.env.JWT_SECRET;
    delete process.env.JWT_SECRET;
    getAuth.mockReturnValue({ verifyIdToken: jest.fn().mockRejectedValue(new Error('expired')) });
    const req = { headers: { authorization: 'Bearer synthetic-invalid-token' } };
    const next = jest.fn();
    await authenticateUser(req, {}, next);
    expect(next.mock.calls[0][0]).toMatchObject({ statusCode: 401, code: 'INVALID_TOKEN' });
    if (previousSecret === undefined) delete process.env.JWT_SECRET;
    else process.env.JWT_SECRET = previousSecret;
  });

  test('ordinary and inactive admins are rejected by both equivalent gates', () => {
    for (const profile of [
      resolveAuthorization({ role: 'user', status: 'active' }),
      resolveAuthorization({ role: 'admin', status: 'inactive' }),
    ]) {
      const errors = [];
      requireAdmin({ user: profile }, {}, (error) => errors.push(error));
      authMiddleware.adminMiddleware({ user: profile }, {}, (error) => errors.push(error));
      expect(errors).toHaveLength(2);
      expect(errors.every((error) => error.statusCode === 403)).toBe(true);
    }
  });

  test('superadmin passes both equivalent admin gates', () => {
    const profile = resolveAuthorization({ role: 'superadmin', status: 'active' });
    let currentPassed = false;
    let legacyPassed = false;
    requireAdmin({ user: profile }, {}, () => { currentPassed = true; });
    authMiddleware.adminMiddleware({ user: profile }, {}, () => { legacyPassed = true; });
    expect(currentPassed).toBe(true);
    expect(legacyPassed).toBe(true);
  });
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
