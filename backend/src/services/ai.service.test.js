const mockGenerateContent = jest.fn();

jest.mock('@google-cloud/vertexai', () => ({
  VertexAI: jest.fn().mockImplementation(() => ({
    getGenerativeModel: jest.fn(() => ({ generateContent: (...args) => mockGenerateContent(...args) })),
  })),
}));

const aiService = require('./ai.service');
const { AIService } = aiService;

describe('AIService Vertex AI request timeout', () => {
  const previousTimeout = process.env.VERTEX_AI_TIMEOUT_MS;

  beforeEach(() => {
    jest.clearAllMocks();
    process.env.VERTEX_AI_TIMEOUT_MS = '10';
    aiService.initialized = false;
    aiService.vertexAI = null;
    mockGenerateContent.mockReturnValue(new Promise(() => {}));
  });

  afterAll(() => {
    if (previousTimeout === undefined) delete process.env.VERTEX_AI_TIMEOUT_MS;
    else process.env.VERTEX_AI_TIMEOUT_MS = previousTimeout;
  });

  test('rejects a stalled Vertex AI call as a 504 AI_TIMEOUT error', async () => {
    await expect(aiService.analyzeBudget([], {})).rejects.toMatchObject({
      statusCode: 504,
      code: 'AI_TIMEOUT',
      message: expect.stringContaining('Délai dépassé'),
    });
  });
});


function buildDb() {
  const transactionsGet = jest.fn().mockResolvedValue({
    docs: [
      { data: () => ({ amount: 15000, type: 'expense', category: 'Transport', date: '2026-11-01', merchant: 'Private merchant' }) },
      { data: () => ({ amount: 250000, type: 'income', category: 'Salaire', date: '2026-11-02' }) },
    ],
  });
  const budgetsGet = jest.fn().mockResolvedValue({
    docs: [
      { data: () => ({ category: 'Transport', limitAmount: 50000, status: 'active' }) },
      { data: () => ({ category: 'Archive', limitAmount: 1, status: 'archived' }) },
    ],
  });
  const profileGet = jest.fn().mockResolvedValue({
    exists: true,
    data: () => ({ email: 'private@example.test', displayName: 'Private User', currency: 'XOF', locale: 'fr-CI' }),
  });

  return {
    collection: jest.fn((name) => {
      if (name === 'transactions') {
        return { where: jest.fn(() => ({ limit: jest.fn(() => ({ get: transactionsGet })) })) };
      }
      if (name === 'users') {
        return {
          doc: jest.fn(() => ({
            get: profileGet,
            collection: jest.fn(() => ({ get: budgetsGet })),
          })),
        };
      }
      throw new Error(`Unexpected collection ${name}`);
    }),
  };
}

describe('AIService', () => {
  const originalEnvironment = { ...process.env };

  beforeEach(() => {
    process.env = {
      ...originalEnvironment,
      FINTRACE_AI_ENABLED: 'true',
      VERTEX_AI_PROJECT_ID: 'fintrace-green-staging',
      VERTEX_AI_LOCATION: 'us-central1',
      VERTEX_AI_MODEL: 'gemini-2.5-flash',
    };
  });

  afterEach(() => {
    process.env = { ...originalEnvironment };
    jest.clearAllMocks();
  });

  test('fails closed when AI is disabled', async () => {
    process.env.FINTRACE_AI_ENABLED = 'false';
    const vertexFactory = jest.fn();
    const service = new AIService({ vertexFactory, dbFactory: buildDb });

    await expect(service.analyzeBudgetForUser('alice')).rejects.toMatchObject({
      statusCode: 503,
      code: 'AI_UNAVAILABLE',
    });
    expect(vertexFactory).not.toHaveBeenCalled();
  });

  test('derives the budget context from the authenticated user data only', async () => {
    const generateContent = jest.fn().mockResolvedValue({
      response: Promise.resolve({
        text: () => JSON.stringify({
          insights: [{ type: 'budget', priority: 'high', title: 'Budget', description: 'Suivez le budget', actionableSteps: ['Réduire'], potentialSavings: 5000, data: {} }],
        }),
      }),
    });
    const getGenerativeModel = jest.fn(() => ({ generateContent }));
    const vertexFactory = jest.fn(() => ({ getGenerativeModel }));
    const db = buildDb();
    const service = new AIService({ vertexFactory, dbFactory: () => db });

    const result = await service.analyzeBudgetForUser('alice');

    expect(result.insights).toHaveLength(1);
    expect(db.collection).toHaveBeenCalledWith('transactions');
    expect(generateContent).toHaveBeenCalledTimes(1);
    const prompt = generateContent.mock.calls[0][0];
    expect(prompt).toContain('Transport');
    expect(prompt).not.toContain('private@example.test');
    expect(prompt).not.toContain('Private User');
    expect(prompt).not.toContain('Private merchant');
    expect(getGenerativeModel).toHaveBeenCalledWith(expect.objectContaining({
      model: 'gemini-2.5-flash',
      generationConfig: expect.objectContaining({ responseMimeType: 'application/json' }),
    }));
  });

  test('returns a controlled error when the model output is not JSON', async () => {
    const vertexFactory = jest.fn(() => ({
      getGenerativeModel: () => ({
        generateContent: jest.fn().mockResolvedValue({
          response: Promise.resolve({ text: () => 'non structured result' }),
        }),
      }),
    }));
    const service = new AIService({ vertexFactory, dbFactory: buildDb });

    await expect(service.analyzeBudgetForUser('alice')).rejects.toMatchObject({
      statusCode: 502,
      code: 'AI_INVALID_RESPONSE',
    });
  });
});
