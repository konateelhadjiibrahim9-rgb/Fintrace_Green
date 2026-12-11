const mockGenerateContent = jest.fn();

jest.mock('@google-cloud/vertexai', () => ({
  VertexAI: jest.fn().mockImplementation(() => ({
    getGenerativeModel: jest.fn(() => ({ generateContent: (...args) => mockGenerateContent(...args) })),
  })),
}));

const aiService = require('./ai.service');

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
