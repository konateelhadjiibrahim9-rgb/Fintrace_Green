jest.mock('../services/ai.service', () => ({
  analyzeBudget: jest.fn(),
  analyzeESG: jest.fn(),
}));
jest.mock('../utils/logger', () => ({ info: jest.fn(), error: jest.fn() }));
jest.mock('../middleware/auth', () => ({
  authenticateUser: function authenticateUser(req, res, next) { return next(); },
}));
jest.mock('../middleware/premiumAuthorization', () => ({
  requirePremium: function requirePremium(req, res, next) { return next(); },
}));

const aiService = require('../services/ai.service');
const controller = require('./ai.controller');
const aiRoutes = require('../routes/ai.routes');
const { validationResult } = require('express-validator');

function response() {
  return {
    statusCode: 200,
    status(code) { this.statusCode = code; return this; },
    json(body) { this.body = body; return this; },
  };
}

describe('WO-09 authenticated AI API payload contracts', () => {
  beforeEach(() => jest.clearAllMocks());

  test.each(['/budget', '/esg'])(
    '%s route requires Firebase user authentication before request validation',
    (path) => {
      const route = aiRoutes.stack.find((layer) => layer.route?.path === path)?.route;
      expect(route).toBeDefined();
      expect(route.stack[0].handle.name).toBe('authenticateUser');
      expect(route.stack[1].handle.name).toBe('requirePremium');
      expect(route.stack.length).toBeGreaterThan(1);
    },
  );

  test('budget validator rejects a missing or invalid calendar period', async () => {
    const route = aiRoutes.stack.find((layer) => layer.route?.path === '/budget')?.route;
    expect(route.stack).toHaveLength(8);
    const req = {
      body: {
        transactions: [],
        budget: { byCategory: {}, period: { year: 2026, month: 13 } },
      },
    };
    for (const layer of route.stack.slice(2, -1)) {
      await layer.handle(req, {}, (error) => { if (error) throw error; });
    }
    expect(validationResult(req).array()).toEqual(
      expect.arrayContaining([
        expect.objectContaining({ path: 'budget.period.month' }),
      ]),
    );

    const validReq = {
      body: {
        transactions: [],
        budget: { byCategory: {}, period: { year: 2026, month: 12 } },
      },
    };
    for (const layer of route.stack.slice(2, -1)) {
      await layer.handle(validReq, {}, (error) => { if (error) throw error; });
    }
    expect(validationResult(validReq).isEmpty()).toBe(true);
  });

  test.each(['/budget', '/esg'])(
    '%s validator caps remote transaction payloads at 100 items',
    async (path) => {
      const route = aiRoutes.stack.find((layer) => layer.route?.path === path)?.route;
      const req = {
        body: {
          transactions: Array.from({ length: 101 }, (_, id) => ({ id })),
          ...(path === '/budget'
            ? { budget: { period: { year: 2026, month: 12 } } }
            : {}),
        },
      };
      for (const layer of route.stack.slice(2, -1)) {
        await layer.handle(req, {}, (error) => { if (error) throw error; });
      }
      expect(validationResult(req).array()).toEqual(
        expect.arrayContaining([
          expect.objectContaining({ path: 'transactions' }),
        ]),
      );
    },
  );

  test('budget contract forwards transactions and by-category budgets', async () => {
    const transactions = [{ id: 'tx-1', type: 'expense', amount: 1200, category: 'Transport' }];
    const budget = {
      byCategory: { Transport: 5000 },
      period: { year: 2026, month: 12 },
    };
    const analysis = { recommendations: ['Réduire les trajets courts'] };
    aiService.analyzeBudget.mockResolvedValue(analysis);
    const res = response();

    await controller.analyzeBudget({
      body: { transactions, budget }, user: { uid: 'user-1' },
    }, res);

    expect(aiService.analyzeBudget).toHaveBeenCalledWith(transactions, budget);
    expect(res.body).toEqual({ success: true, data: analysis });
  });

  test('ESG contract forwards only transactions under the common data envelope', async () => {
    const transactions = [{ id: 'tx-2', type: 'expense', amount: 900, category: 'Transport' }];
    const analysis = { esgScore: { overall: 72 }, recommendations: ['Transport collectif'] };
    aiService.analyzeESG.mockResolvedValue(analysis);
    const res = response();

    await controller.analyzeESG({ body: { transactions }, user: { uid: 'user-1' } }, res);

    expect(aiService.analyzeESG).toHaveBeenCalledWith(transactions);
    expect(res.body).toEqual({ success: true, data: analysis });
  });
});
