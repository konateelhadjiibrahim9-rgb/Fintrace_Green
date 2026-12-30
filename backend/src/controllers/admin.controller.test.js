jest.mock('bcryptjs', () => ({ hash: jest.fn().mockResolvedValue('hash') }));
jest.mock('../config/firebase', () => ({ getDb: jest.fn() }));
jest.mock('../utils/logger', () => ({ info: jest.fn(), error: jest.fn() }));

const { getDb } = require('../config/firebase');
const adminController = require('./admin.controller');

function response() {
  return { status: jest.fn().mockReturnThis(), json: jest.fn() };
}

describe('admin role validation', () => {
  let controller;
  let req;
  let res;
  let next;
  let add;

  beforeEach(() => {
    controller = adminController;
    req = { body: { email: 'a@example.test', password: 'synthetic', fullName: 'Admin', role: 'admin', permissions: [] }, user: { uid: 'super-1', email: 's@example.test' } };
    res = response();
    next = jest.fn();
    add = jest.fn().mockResolvedValue({ id: 'admin-1' });
    const auditAdd = jest.fn().mockResolvedValue({ id: 'audit-1' });
    getDb.mockReturnValue({ collection: jest.fn((name) => name === 'admins'
      ? { where: () => ({ get: async () => ({ empty: true }) }), add }
      : { add: auditAdd }) });
  });

  test.each(['admin', 'superadmin', 'super_admin'])('accepts role %s', async (role) => {
    req.body.role = role;
    await controller.createAdmin(req, res, next);
    expect(add).toHaveBeenCalledTimes(1);
    expect(res.status).toHaveBeenCalledWith(201);
    expect(next).not.toHaveBeenCalled();
  });

  test.each(['user', 'owner', '', null, 'root'])('rejects unsupported role %s', async (role) => {
    req.body.role = role;
    await controller.createAdmin(req, res, next);
    expect(add).not.toHaveBeenCalled();
    expect(next.mock.calls[0][0].code).toBe('INVALID_ADMIN_ROLE');
  });

  test('rejects non-array permissions', async () => {
    req.body.permissions = 'all';
    await controller.createAdmin(req, res, next);
    expect(add).not.toHaveBeenCalled();
    expect(next.mock.calls[0][0].code).toBe('INVALID_ADMIN_PERMISSIONS');
  });
});
