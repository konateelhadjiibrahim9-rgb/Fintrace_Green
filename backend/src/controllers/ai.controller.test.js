jest.mock('../services/ai.service', () => ({
  analyzeESG: jest.fn().mockResolvedValue({ score: 80 }),
  analyzeBudget: jest.fn().mockResolvedValue({ summary: 'synthetic result' }),
  analyzeReceipt: jest.fn().mockResolvedValue({ total: 100 }),
  analyzeBudgetForUser: jest.fn(),
  analyzeESGForUser: jest.fn(),
}));
jest.mock('../utils/logger', () => ({
  info: jest.fn(),
  error: jest.fn(),
}));

const aiService = require('../services/ai.service');
const logger = require('../utils/logger');
const aiController = require('./ai.controller');

const SYNTHETIC_UID = 'synthetic-test-user-uid';

function response() {
  return {
    status: jest.fn().mockReturnThis(),
    json: jest.fn(),
  };
}

describe('AI controller logging', () => {
  beforeEach(() => {
    logger.info.mockClear();
    logger.error.mockClear();
    aiService.analyzeESG.mockClear();
    aiService.analyzeBudget.mockClear();
    aiService.analyzeReceipt.mockClear();
  });

  test.each([
    ['ESG', 'analyzeESG', { transactions: [], userProfile: {} }],
    ['budget', 'analyzeBudget', { transactions: [], budget: {} }],
  ])('does not log the authenticated UID for %s analysis', async (_label, method, body) => {
    await aiController[method]({ user: { uid: SYNTHETIC_UID }, body }, response());

    expect(logger.info).toHaveBeenCalled();
    expect(JSON.stringify(logger.info.mock.calls)).not.toContain(SYNTHETIC_UID);
  });

  test('does not log the authenticated UID for receipt analysis', async () => {
    await aiController.analyzeReceipt({
      user: { uid: SYNTHETIC_UID },
      file: { buffer: Buffer.from('synthetic image'), size: 15 },
    }, response());

    expect(logger.info).toHaveBeenCalled();
    expect(JSON.stringify(logger.info.mock.calls)).not.toContain(SYNTHETIC_UID);
  });
});


describe('AIController', () => {
  afterEach(() => jest.clearAllMocks());

  test('uses the authenticated UID and ignores client-provided transactions', async () => {
    aiService.analyzeBudgetForUser.mockResolvedValue({ insights: [] });
    const res = { json: jest.fn() };
    const next = jest.fn();

    await aiController.analyzeBudget({
      user: { uid: 'alice' },
      body: { userId: 'mallory', transactions: [{ amount: 9999999 }] },
    }, res, next);

    expect(aiService.analyzeBudgetForUser).toHaveBeenCalledWith('alice');
    expect(res.json).toHaveBeenCalledWith({ success: true, data: { insights: [] } });
    expect(next).not.toHaveBeenCalled();
  });

  test('rejects AI requests without an authenticated server UID', async () => {
    const next = jest.fn();

    await aiController.analyzeESG({ body: {} }, {}, next);

    expect(next).toHaveBeenCalledWith(expect.objectContaining({
      statusCode: 401,
      code: 'AUTH_REQUIRED',
    }));
    expect(aiService.analyzeESGForUser).not.toHaveBeenCalled();
  });
});
