jest.mock('../config/firebase', () => ({
  getDb: jest.fn(),
  getAuth: jest.fn(),
}));

const { getDb } = require('../config/firebase');
const userService = require('./user.service');

describe('user privilege mutation authorization', () => {
  beforeEach(() => jest.clearAllMocks());

  test.each([
    ['role', { role: 'admin' }],
    ['subscription', { subscription: 'premium' }],
  ])('rejects standard-admin changes to %s before any database write', async (_field, payload) => {
    await expect(userService.updateUser('target-user', payload))
      .rejects.toMatchObject({ statusCode: 403, code: 'SUPERADMIN_REQUIRED' });
    expect(getDb).not.toHaveBeenCalled();
  });

  test('allows protected changes only when the caller was authorized as superadmin', async () => {
    const update = jest.fn().mockResolvedValue(undefined);
    const get = jest.fn()
      .mockResolvedValueOnce({ exists: true })
      .mockResolvedValueOnce({ exists: true, data: () => ({ role: 'admin' }) });
    const db = {
      collection: () => ({ doc: () => ({ get, update }) }),
    };
    getDb.mockReturnValue(db);

    await userService.updateUser('target-user', { role: 'admin' }, {
      allowPrivilegeChanges: true,
    });

    expect(update).toHaveBeenCalledWith(expect.objectContaining({ role: 'admin' }));
  });
});
