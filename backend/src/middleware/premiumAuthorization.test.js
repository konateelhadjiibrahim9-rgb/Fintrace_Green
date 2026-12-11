jest.mock('../config/firebase', () => ({ getDb: jest.fn() }));

const { getDb } = require('../config/firebase');
const { requirePremium } = require('./premiumAuthorization');

function setSubscriptions(subscriptions) {
  getDb.mockReturnValue({
    collection: jest.fn(() => ({
      where: jest.fn(() => ({
        get: jest.fn(async () => ({
          docs: subscriptions.map((subscription) => ({ data: () => subscription })),
        })),
      })),
    })),
  });
}

describe('requirePremium', () => {
  beforeEach(() => jest.clearAllMocks());

  test('allows a current Premium entitlement resolved from server records', async () => {
    setSubscriptions([{
      tier: 'premium',
      status: 'active',
      endDate: { toDate: () => new Date(Date.now() + 60_000) },
    }]);
    const req = { user: { uid: 'user-1' } };
    const next = jest.fn();

    await requirePremium(req, {}, next);

    expect(req.entitlement.isPremium).toBe(true);
    expect(next).toHaveBeenCalledWith();
    expect(getDb().collection).toHaveBeenCalledWith('subscriptions');
  });

  test.each([
    ['no subscription', []],
    ['free subscription', [{ tier: 'free', status: 'active' }]],
    ['expired Premium subscription', [{
      tier: 'premium',
      status: 'active',
      endDate: { toDate: () => new Date(Date.now() - 60_000) },
    }]],
  ])('denies %s with PREMIUM_REQUIRED', async (_label, subscriptions) => {
    setSubscriptions(subscriptions);
    const next = jest.fn();

    await requirePremium({ user: { uid: 'user-1' } }, {}, next);

    expect(next).toHaveBeenCalledWith(
      expect.objectContaining({ statusCode: 403, code: 'PREMIUM_REQUIRED' }),
    );
  });
});
