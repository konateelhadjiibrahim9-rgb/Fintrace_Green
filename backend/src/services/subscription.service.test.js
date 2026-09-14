jest.mock('../config/firebase', () => ({
  getDb: jest.fn(),
}));

const { getDb } = require('../config/firebase');
const subscriptionService = require('./subscription.service');

function timestamp(date) {
  return { toDate: () => date };
}

function doc(id, data) {
  return { id, data: () => data };
}

describe('SubscriptionService', () => {
  afterEach(() => jest.clearAllMocks());

  test('derives expired status before calculating admin statistics', async () => {
    const now = Date.now();
    const db = {
      collection: jest.fn(() => ({
        get: jest.fn().mockResolvedValue({
          docs: [
            doc('stale-active', {
              status: 'active',
              tier: 'premium',
              endDate: timestamp(new Date(now - 60_000)),
            }),
            doc('active', {
              status: 'active',
              tier: 'premium',
              endDate: timestamp(new Date(now + 86_400_000)),
            }),
            doc('trial', {
              status: 'trial',
              tier: 'premium',
              endDate: timestamp(new Date(now + 86_400_000)),
            }),
          ],
        }),
      })),
    };
    getDb.mockReturnValue(db);

    const stats = await subscriptionService.getSubscriptionStats();

    expect(stats.total).toBe(3);
    expect(stats.active).toBe(1);
    expect(stats.trial).toBe(1);
    expect(stats.expired).toBe(1);
    expect(stats.premiumActive).toBe(1);
  });

  test('does not return an expired document in the active admin filter', async () => {
    const now = Date.now();
    const query = {
      where: jest.fn().mockReturnThis(),
      get: jest.fn().mockResolvedValue({
        docs: [
          doc('stale-active', {
            status: 'active',
            tier: 'premium',
            endDate: timestamp(new Date(now - 60_000)),
          }),
          doc('active', {
            status: 'active',
            tier: 'premium',
            endDate: timestamp(new Date(now + 60_000)),
          }),
        ],
      }),
    };
    const db = {
      collection: jest.fn((name) => name === 'users'
        ? { doc: () => ({ get: jest.fn().mockResolvedValue({ exists: false }) }) }
        : query),
    };
    getDb.mockReturnValue(db);

    const result = await subscriptionService.getAllSubscriptions({ status: 'active' });

    expect(result.pagination.total).toBe(1);
    expect(result.subscriptions.map((item) => item.id)).toEqual(['active']);
  });

  test('cancels only currently effective subscriptions for the authenticated user', async () => {
    const now = Date.now();
    const updates = [];
    const docs = [
      {
        ref: { id: 'expired-ref' },
        data: () => ({ status: 'active', endDate: timestamp(new Date(now - 60_000)) }),
      },
      {
        ref: { id: 'current-ref' },
        data: () => ({ status: 'active', endDate: timestamp(new Date(now + 60_000)) }),
      },
    ];
    const batch = {
      update: jest.fn((ref, data) => updates.push({ ref, data })),
      commit: jest.fn().mockResolvedValue(undefined),
    };
    const query = {
      where: jest.fn().mockReturnThis(),
      get: jest.fn().mockResolvedValue({ docs }),
    };
    const db = {
      collection: jest.fn(() => query),
      batch: jest.fn(() => batch),
    };
    getDb.mockReturnValue(db);

    const result = await subscriptionService.cancelCurrentSubscriptionForUser('user-1');

    expect(result).toEqual({ cancelled: 1 });
    expect(updates).toHaveLength(1);
    expect(updates[0].ref.id).toBe('current-ref');
    expect(batch.commit).toHaveBeenCalledTimes(1);
  });
});
