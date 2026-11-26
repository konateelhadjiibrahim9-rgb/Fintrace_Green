jest.mock('../services/ai.service', () => ({
  analyzeBudgetForUser: jest.fn(),
  analyzeESGForUser: jest.fn(),
  analyzeReceipt: jest.fn(),
}));

const aiService = require('../services/ai.service');
const controller = require('./ai.controller');

describe('AIController', () => {
  afterEach(() => jest.clearAllMocks());

  test('uses the authenticated UID and ignores client-provided transactions', async () => {
    aiService.analyzeBudgetForUser.mockResolvedValue({ insights: [] });
    const res = { json: jest.fn() };
    const next = jest.fn();

    await controller.analyzeBudget({
      user: { uid: 'alice' },
      body: { userId: 'mallory', transactions: [{ amount: 9999999 }] },
    }, res, next);

    expect(aiService.analyzeBudgetForUser).toHaveBeenCalledWith('alice');
    expect(res.json).toHaveBeenCalledWith({ success: true, data: { insights: [] } });
    expect(next).not.toHaveBeenCalled();
  });

  test('rejects AI requests without an authenticated server UID', async () => {
    const next = jest.fn();

    await controller.analyzeESG({ body: {} }, {}, next);

    expect(next).toHaveBeenCalledWith(expect.objectContaining({
      statusCode: 401,
      code: 'AUTH_REQUIRED',
    }));
    expect(aiService.analyzeESGForUser).not.toHaveBeenCalled();
  });
});
