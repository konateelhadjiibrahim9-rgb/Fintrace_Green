jest.mock('../config/firebase', () => ({
  getDb: jest.fn(),
  getAuth: jest.fn(),
}));

const { getDb, getAuth } = require('../config/firebase');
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

describe('admin account protection', () => {
  const standardAdmin = { uid: 'admin-1', isAdmin: true, isSuperAdmin: false };
  const superAdmin = { uid: 'super-1', isAdmin: true, isSuperAdmin: true };

  beforeEach(() => jest.clearAllMocks());

  function mockUserDoc(profile) {
    const update = jest.fn().mockResolvedValue(undefined);
    const get = jest.fn().mockResolvedValue({ exists: true, data: () => profile });
    getDb.mockReturnValue({ collection: () => ({ doc: () => ({ get, update }) }) });
    return { update };
  }

  test('a standard admin cannot suspend an admin account', async () => {
    const { update } = mockUserDoc({ role: 'superadmin' });
    await expect(userService.updateUser('target', { status: 'suspended' }, { actor: standardAdmin }))
      .rejects.toMatchObject({ statusCode: 403, code: 'SUPERADMIN_REQUIRED' });
    expect(update).not.toHaveBeenCalled();
  });

  test('a standard admin cannot delete an admin account', async () => {
    const { update } = mockUserDoc({ role: 'admin' });
    await expect(userService.deleteUser('target', { actor: standardAdmin }))
      .rejects.toMatchObject({ statusCode: 403, code: 'SUPERADMIN_REQUIRED' });
    expect(update).not.toHaveBeenCalled();
  });

  test('nobody can delete their own account through the admin API', async () => {
    await expect(userService.deleteUser('admin-1', { actor: standardAdmin }))
      .rejects.toMatchObject({ statusCode: 403, code: 'SELF_DELETE_FORBIDDEN' });
    expect(getDb).not.toHaveBeenCalled();
    expect(getAuth).not.toHaveBeenCalled();
  });

  test('nobody can change their own status', async () => {
    mockUserDoc({ role: 'admin' });
    await expect(userService.updateUser('super-1', { status: 'inactive' }, { actor: superAdmin }))
      .rejects.toMatchObject({ code: 'SELF_STATUS_FORBIDDEN' });
  });

  test('createUser downgrades privileged fields when the caller is not a superadmin', async () => {
    const set = jest.fn().mockResolvedValue(undefined);
    getDb.mockReturnValue({ collection: () => ({ doc: () => ({ set }) }) });
    getAuth.mockReturnValue({
      getUserByEmail: jest.fn().mockRejectedValue(new Error('not found')),
      createUser: jest.fn().mockResolvedValue({ uid: 'new-user' }),
    });

    await userService.createUser({
      email: 'new@fintrace.ci',
      password: 'Str0ng!Passw0rd',
      role: 'superadmin',
      isAdmin: true,
      permissions: ['*'],
      subscription: 'premium',
    });

    expect(set).toHaveBeenCalledWith(expect.objectContaining({
      role: 'user',
      isAdmin: false,
      permissions: [],
      subscription: 'free',
    }));
  });
});
