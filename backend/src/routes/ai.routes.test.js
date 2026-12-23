jest.mock('../middleware/premiumAuthorization', () => ({ requirePremium: (req, res, next) => next() }));

jest.mock('../middleware/auth', () => ({
  authenticateUser: (req, res, next) => {
    req.user = { uid: 'user-123' };
    next();
  },
}));

jest.mock('../services/ai.service', () => ({
  analyzeESG: jest.fn(),
  analyzeBudget: jest.fn(),
  analyzeReceipt: jest.fn(),
}));

const express = require('express');
const routes = require('./ai.routes');
const aiService = require('../services/ai.service');
const { errorHandler } = require('../middleware/errorHandler');

describe('AI routes validation and receipt upload', () => {
  let server;
  let baseUrl;

  beforeAll(async () => {
    const app = express();
    app.use(express.json({ limit: '10mb' }));
    app.use('/api/ai', routes);
    app.use(errorHandler);
    server = app.listen(0);
    await new Promise((resolve) => server.once('listening', resolve));
    baseUrl = `http://127.0.0.1:${server.address().port}/api/ai`;
  });

  afterAll(async () => new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve())));

  beforeEach(() => {
    jest.clearAllMocks();
    aiService.analyzeBudget.mockResolvedValue({ recommendations: [] });
    aiService.analyzeESG.mockResolvedValue({ esgScore: { overall: 80 } });
    aiService.analyzeReceipt.mockResolvedValue({ merchant: 'Test' });
  });

  test('rejects oversized transaction lists and mismatched user identity with common error shape', async () => {
    const response = await fetch(`${baseUrl}/budget`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ transactions: [{ uid: 'other-user' }], budget: {} }),
    });
    const body = await response.json();
    expect(response.status).toBe(400);
    expect(body).toMatchObject({ success: false, error: { code: 'AI_VALIDATION_ERROR', message: 'Données IA invalides' } });
    expect(aiService.analyzeBudget).not.toHaveBeenCalled();
  });

  test('accepts bounded ESG payloads and returns the standard success shape', async () => {
    const response = await fetch(`${baseUrl}/esg`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ transactions: [{ amount: 100 }], userProfile: { uid: 'user-123' } }),
    });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ success: true, data: { esgScore: { overall: 80 } } });
    expect(aiService.analyzeESG).toHaveBeenCalledWith([{ amount: 100 }], { uid: 'user-123' });
  });

  test('uses the shared error response envelope for AI provider failures', async () => {
    aiService.analyzeBudget.mockRejectedValue(Object.assign(new Error('AI provider unavailable'), {
      statusCode: 502,
      code: 'AI_PROVIDER_ERROR',
      isOperational: true,
    }));
    const response = await fetch(`${baseUrl}/budget`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ transactions: [], budget: { period: { year: 2026, month: 12 } } }),
    });
    expect(response.status).toBe(502);
    expect(await response.json()).toMatchObject({
      success: false,
      error: { code: 'AI_PROVIDER_ERROR', message: 'AI provider unavailable' },
    });
  });

  test('rejects an image whose declared image MIME does not match a supported signature', async () => {
    const form = new FormData();
    form.append('image', new Blob(['not an image'], { type: 'image/png' }), 'receipt.png');
    const response = await fetch(`${baseUrl}/receipt`, { method: 'POST', body: form });
    const body = await response.json();
    expect(response.status).toBe(415);
    expect(body.error.code).toBe('AI_IMAGE_TYPE_INVALID');
    expect(aiService.analyzeReceipt).not.toHaveBeenCalled();
  });

  test('passes the detected image MIME to the receipt service', async () => {
    const form = new FormData();
    const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
    form.append('image', new Blob([png], { type: 'image/png' }), 'receipt.png');
    const response = await fetch(`${baseUrl}/receipt`, { method: 'POST', body: form });
    expect(response.status).toBe(200);
    expect(aiService.analyzeReceipt).toHaveBeenCalledWith(expect.any(Buffer), 'image/png');
  });

  test('maps Multer file-size errors to HTTP 413', async () => {
    const form = new FormData();
    form.append('image', new Blob([Buffer.alloc(5 * 1024 * 1024 + 1)], { type: 'image/jpeg' }), 'large.jpg');
    const response = await fetch(`${baseUrl}/receipt`, { method: 'POST', body: form });
    const body = await response.json();
    expect(response.status).toBe(413);
    expect(body.error.code).toBe('AI_IMAGE_TOO_LARGE');
  });
});
