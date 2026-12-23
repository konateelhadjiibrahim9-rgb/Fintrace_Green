jest.mock('../config/firebase', () => ({ getDb: jest.fn(), getAuth: jest.fn() }));
jest.mock('firebase-admin', () => ({
  firestore: { Timestamp: { now: () => ({ toDate: () => new Date('2026-12-10T00:00:00.000Z') }) } },
}));

const { getDb } = require('../config/firebase');
const businessService = require('./business.service');

function fakeDb() {
  const businesses = new Map([
    ['shop-1', { name: 'Boutique A', status: 'active', ownerUid: 'alice' }],
  ]);
  const members = new Map([
    ['shop-1/alice', { uid: 'alice', role: 'owner', status: 'active' }],
    ['shop-1/manager', { uid: 'manager', role: 'manager', status: 'active' }],
    ['shop-1/staff', { uid: 'staff', role: 'member', status: 'active' }],
  ]);
  const updates = jest.fn(async () => {});
  const businessRef = (businessId) => ({
    get: async () => ({ exists: businesses.has(businessId), data: () => businesses.get(businessId) }),
    collection: () => ({
      doc: (uid) => ({
        get: async () => ({
          exists: members.has(`${businessId}/${uid}`),
          data: () => members.get(`${businessId}/${uid}`),
        }),
        update: updates,
      }),
    }),
  });
  return {
    collection: () => ({ doc: businessRef }),
    updates,
  };
}

describe('BusinessService authorization', () => {
  let db;

  beforeEach(() => {
    db = fakeDb();
    getDb.mockReturnValue(db);
  });

  test('a user without an active membership cannot read another business', async () => {
    await expect(businessService.getBusiness('bob', 'shop-1')).rejects.toMatchObject({
      statusCode: 403,
      code: 'BUSINESS_ACCESS_DENIED',
    });
  });

  test('a manager cannot change another member role', async () => {
    await expect(
      businessService.updateMemberRole('manager', 'shop-1', 'staff', { role: 'viewer' }),
    ).rejects.toMatchObject({ statusCode: 403, code: 'BUSINESS_OWNER_REQUIRED' });
    expect(db.updates).not.toHaveBeenCalled();
  });

  test('the owner cannot remove their own owner role through member updates', async () => {
    await expect(
      businessService.updateMemberRole('alice', 'shop-1', 'alice', { role: 'viewer' }),
    ).rejects.toMatchObject({ statusCode: 409, code: 'OWNER_ROLE_IMMUTABLE' });
    expect(db.updates).not.toHaveBeenCalled();
  });
});
