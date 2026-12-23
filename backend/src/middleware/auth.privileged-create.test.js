jest.mock('../config/firebase', () => ({
  getDb: jest.fn(),
  getAuth: jest.fn(),
}));

const { requireSuperAdminForPrivilegedCreate } = require('./auth');

function run(user, body) {
  const next = jest.fn();
  requireSuperAdminForPrivilegedCreate({ user, body }, {}, next);
  return next;
}

const admin = { uid: 'admin-1', isAdmin: true, isSuperAdmin: false };
const superAdmin = { uid: 'super-1', isAdmin: true, isSuperAdmin: true };

describe('requireSuperAdminForPrivilegedCreate', () => {
  test.each([
    ['no privileged field', { email: 'a@b.ci' }],
    ['explicit standard role', { email: 'a@b.ci', role: 'user' }],
    ['free subscription', { email: 'a@b.ci', subscription: 'free' }],
    ['empty permissions', { email: 'a@b.ci', permissions: [] }],
    ['isAdmin false', { email: 'a@b.ci', isAdmin: false }],
  ])('lets a standard admin create a regular user (%s)', (_label, body) => {
    expect(run(admin, body)).toHaveBeenCalledWith();
  });

  test.each([
    ['role admin', { role: 'admin' }],
    ['role superadmin', { role: 'superadmin' }],
    ['role with odd casing', { role: ' SuperAdmin ' }],
    ['isAdmin true', { isAdmin: true }],
    ['permissions', { permissions: ['users.delete'] }],
    ['premium subscription', { subscription: 'premium' }],
  ])('blocks a standard admin from creating a privileged account (%s)', (_label, body) => {
    expect(run(admin, body)).toHaveBeenCalledWith(
      expect.objectContaining({ statusCode: 403, code: 'SUPERADMIN_REQUIRED' }),
    );
  });

  test('lets a superadmin create a privileged account', () => {
    expect(run(superAdmin, { role: 'admin', isAdmin: true })).toHaveBeenCalledWith();
  });
});
