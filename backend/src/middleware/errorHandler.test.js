jest.mock('../utils/logger', () => ({ error: jest.fn() }));

const logger = require('../utils/logger');
const { errorHandler } = require('./errorHandler');

function runErrorHandler(path, body) {
  const response = {
    status: jest.fn().mockReturnThis(),
    json: jest.fn(),
  };

  errorHandler(new Error('synthetic failure'), {
    method: 'POST',
    path,
    body,
    params: {},
  }, response, jest.fn());

  return { response, logMetadata: logger.error.mock.calls.at(-1)[1] };
}

describe('errorHandler request body logging', () => {
  beforeEach(() => logger.error.mockClear());

  test('omits arbitrary financial payload fields on AI route errors', () => {
    const body = { transactions: [{ amount: 12500, currency: 'XOF' }] };
    const { logMetadata } = runErrorHandler('/api/ai/budget', body);

    expect(logMetadata.body).toBe('[OMIS: données IA]');
    expect(JSON.stringify(logMetadata)).not.toContain('12500');
    expect(JSON.stringify(logMetadata)).not.toContain('XOF');
  });

  test('keeps the standard key-based redaction for non-AI routes', () => {
    const { logMetadata } = runErrorHandler('/api/accounts', {
      password: 'synthetic-password',
      category: 'food',
    });

    expect(logMetadata.body).toEqual({
      password: '[MASQUÉ]',
      category: 'food',
    });
    expect(JSON.stringify(logMetadata)).not.toContain('synthetic-password');
  });
});
