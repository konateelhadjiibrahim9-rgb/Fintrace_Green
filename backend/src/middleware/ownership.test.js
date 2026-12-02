const {
  requireSelf,
  requireSelfOrAdmin,
  isAdminProfile,
  assertCanManageTarget,
} = require('./ownership');

function run(middleware, req) {
  const next = jest.fn();
  middleware(req, {}, next);
  return next;
}

const user = { uid: 'user-1', isAdmin: false, isSuperAdmin: false };
const admin = { uid: 'admin-1', isAdmin: true, isSuperAdmin: false };
const superAdmin = { uid: 'super-1', isAdmin: true, isSuperAdmin: true };

describe('requireSelf', () => {
  test('lets the owner through', () => {
    const next = run(requireSelf('userId'), { user, params: { userId: 'user-1' } });
    expect(next).toHaveBeenCalledWith();
  });

  test('rejects another user with 403', () => {
    const next = run(requireSelf('userId'), { user, params: { userId: 'victim' } });
    expect(next).toHaveBeenCalledWith(expect.objectContaining({ statusCode: 403, code: 'FORBIDDEN_RESOURCE' }));
  });

  test('rejects an admin acting on someone else (mutations are owner-only)', () => {
    const next = run(requireSelf('userId'), { user: admin, params: { userId: 'victim' } });
    expect(next).toHaveBeenCalledWith(expect.objectContaining({ statusCode: 403 }));
  });

  test('rejects an unauthenticated request with 401', () => {
    const next = run(requireSelf('userId'), { params: { userId: 'victim' } });
    expect(next).toHaveBeenCalledWith(expect.objectContaining({ statusCode: 401, code: 'AUTH_REQUIRED' }));
  });
});

describe('requireSelfOrAdmin', () => {
  test('lets the owner through', () => {
    const next = run(requireSelfOrAdmin('userId'), { user, params: { userId: 'user-1' } });
    expect(next).toHaveBeenCalledWith();
  });

  test('lets an admin through', () => {
    const next = run(requireSelfOrAdmin('userId'), { user: admin, params: { userId: 'victim' } });
    expect(next).toHaveBeenCalledWith();
  });

  test('rejects a standard user acting on someone else', () => {
    const next = run(requireSelfOrAdmin('userId'), { user, params: { userId: 'victim' } });
    expect(next).toHaveBeenCalledWith(expect.objectContaining({ statusCode: 403 }));
  });

  test('rejects an unauthenticated request with 401', () => {
    const next = run(requireSelfOrAdmin('userId'), { params: { userId: 'victim' } });
    expect(next).toHaveBeenCalledWith(expect.objectContaining({ statusCode: 401 }));
  });
});

describe('assertCanManageTarget', () => {
  test.each([['admin'], ['superadmin'], ['super_admin']])(
    'a standard admin cannot manage a %s account',
    (role) => {
      expect(() => assertCanManageTarget(admin, { role })).toThrow(
        expect.objectContaining({ statusCode: 403, code: 'SUPERADMIN_REQUIRED' }),
      );
    },
  );

  test('a standard admin cannot manage an account flagged isAdmin', () => {
    expect(() => assertCanManageTarget(admin, { role: 'user', isAdmin: true })).toThrow(
      expect.objectContaining({ code: 'SUPERADMIN_REQUIRED' }),
    );
  });

  test('a standard admin can manage a regular user', () => {
    expect(() => assertCanManageTarget(admin, { role: 'user' })).not.toThrow();
  });

  test('a superadmin can manage an admin', () => {
    expect(() => assertCanManageTarget(superAdmin, { role: 'admin' })).not.toThrow();
  });

  test('isAdminProfile ignores case and whitespace in the role', () => {
    expect(isAdminProfile({ role: ' SuperAdmin ' })).toBe(true);
    expect(isAdminProfile({ role: 'user' })).toBe(false);
    expect(isAdminProfile(undefined)).toBeFalsy();
  });
});
