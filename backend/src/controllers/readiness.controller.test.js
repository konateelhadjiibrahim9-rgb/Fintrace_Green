jest.mock('../config/firebase', () => ({ getDb: jest.fn() }));

const { getDb } = require('../config/firebase');
const { checkReadiness } = require('./readiness.controller');

function response() {
  return {
    status: jest.fn().mockReturnThis(),
    json: jest.fn().mockReturnThis(),
  };
}

describe('backend readiness', () => {
  afterEach(() => jest.clearAllMocks());

  test('reports ready only after a Firestore read succeeds', async () => {
    getDb.mockReturnValue({
      collection: () => ({ doc: () => ({ get: jest.fn().mockResolvedValue({ exists: false }) }) }),
    });
    const res = response();

    await checkReadiness({}, res);

    expect(res.status).toHaveBeenCalledWith(200);
    expect(res.json).toHaveBeenCalledWith({
      status: 'ready',
      dependencies: { firestore: 'ok' },
    });
  });

  test('returns a redacted unavailable response when Firestore cannot be reached', async () => {
    getDb.mockReturnValue({
      collection: () => ({ doc: () => ({ get: jest.fn().mockRejectedValue(new Error('sensitive SDK detail')) }) }),
    });
    const res = response();

    await checkReadiness({}, res);

    expect(res.status).toHaveBeenCalledWith(503);
    expect(res.json).toHaveBeenCalledWith({
      status: 'unavailable',
      dependencies: { firestore: 'unavailable' },
    });
    expect(JSON.stringify(res.json.mock.calls)).not.toContain('sensitive SDK detail');
  });
});
