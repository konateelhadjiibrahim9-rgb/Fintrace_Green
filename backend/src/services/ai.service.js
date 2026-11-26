const { VertexAI } = require('@google-cloud/vertexai');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

const DEFAULT_LOCATION = 'us-central1';
const DEFAULT_MODEL = 'gemini-2.5-flash';
const MAX_TRANSACTIONS = 100;

function asNumber(value) {
  const number = Number(value);
  return Number.isFinite(number) ? number : 0;
}

function toIsoDate(value) {
  if (!value) return null;
  if (typeof value.toDate === 'function') return value.toDate().toISOString();
  if (value instanceof Date) return value.toISOString();
  if (typeof value === 'string') return value;
  return null;
}

/**
 * Server-side Vertex AI gateway. Financial context is always read from
 * Firestore with the authenticated UID; the mobile client never sends a
 * transaction ledger or a provider key to an AI service.
 */
class AIService {
  constructor({ vertexFactory = (options) => new VertexAI(options), dbFactory = getDb } = {}) {
    this._vertexFactory = vertexFactory;
    this._dbFactory = dbFactory;
    this.vertexAI = null;
  }

  _configuration() {
    if (process.env.FINTRACE_AI_ENABLED !== 'true') {
      throw new AppError('Les analyses IA ne sont pas activées.', 503, 'AI_UNAVAILABLE');
    }

    const project = process.env.VERTEX_AI_PROJECT_ID || process.env.GOOGLE_CLOUD_PROJECT;
    if (!project) {
      throw new AppError('La configuration Vertex AI est incomplète.', 503, 'AI_UNAVAILABLE');
    }

    const privateKey = process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n');
    const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
    const googleAuthOptions = clientEmail && privateKey
      ? { credentials: { client_email: clientEmail, private_key: privateKey, project_id: project } }
      : undefined;

    return {
      project,
      location: process.env.VERTEX_AI_LOCATION || DEFAULT_LOCATION,
      model: process.env.VERTEX_AI_MODEL || DEFAULT_MODEL,
      ...(googleAuthOptions ? { googleAuthOptions } : {}),
    };
  }

  _getVertex() {
    const configuration = this._configuration();
    if (!this.vertexAI) {
      this.vertexAI = this._vertexFactory({
        project: configuration.project,
        location: configuration.location,
        ...(configuration.googleAuthOptions ? { googleAuthOptions: configuration.googleAuthOptions } : {}),
      });
      logger.info('Vertex AI gateway enabled', {
        project: configuration.project,
        location: configuration.location,
        model: configuration.model,
      });
    }
    return { vertexAI: this.vertexAI, model: configuration.model };
  }

  async _financialContext(userId) {
    const db = this._dbFactory();
    const [profileSnapshot, transactionsSnapshot, budgetsSnapshot] = await Promise.all([
      db.collection('users').doc(userId).get(),
      db.collection('transactions').where('userId', '==', userId).limit(MAX_TRANSACTIONS).get(),
      db.collection('users').doc(userId).collection('budgets').get(),
    ]);

    const profile = profileSnapshot.exists ? profileSnapshot.data() : {};
    const transactions = transactionsSnapshot.docs.map((document) => {
      const value = document.data();
      return {
        amount: asNumber(value.amount),
        type: value.type === 'income' ? 'income' : value.type === 'transfer' ? 'transfer' : 'expense',
        category: String(value.category || 'Autre').slice(0, 80),
        date: toIsoDate(value.date || value.transactionDate || value.createdAt),
      };
    });
    const budgets = budgetsSnapshot.docs
      .map((document) => document.data())
      .filter((budget) => String(budget.status || 'active').toLowerCase() === 'active')
      .map((budget) => ({
        category: String(budget.category || 'Autre').slice(0, 80),
        limitAmount: asNumber(budget.limitAmount),
      }));

    return {
      profile: {
        currency: String(profile.currency || 'XOF').slice(0, 10),
        locale: String(profile.locale || 'fr-CI').slice(0, 20),
      },
      transactions,
      budgets,
    };
  }

  _parseJsonResponse(text) {
    const cleaned = String(text || '').trim().replace(/^```json\s*/i, '').replace(/```$/i, '').trim();
    try {
      return JSON.parse(cleaned);
    } catch (_) {
      const match = cleaned.match(/\{[\s\S]*\}/);
      if (!match) throw new AppError('Réponse IA non exploitable.', 502, 'AI_INVALID_RESPONSE');
      try {
        return JSON.parse(match[0]);
      } catch (_) {
        throw new AppError('Réponse IA non exploitable.', 502, 'AI_INVALID_RESPONSE');
      }
    }
  }

  async _generate(prompt) {
    const { vertexAI, model } = this._getVertex();
    try {
      const generativeModel = vertexAI.getGenerativeModel({
        model,
        generationConfig: { temperature: 0.2, maxOutputTokens: 1024, responseMimeType: 'application/json' },
      });
      const result = await generativeModel.generateContent(prompt);
      return this._parseJsonResponse((await result.response).text());
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Vertex AI request failed', { message: error.message });
      throw new AppError('Le service IA est temporairement indisponible.', 502, 'AI_PROVIDER_FAILURE');
    }
  }

  async analyzeBudgetForUser(userId) {
    this._configuration();
    const context = await this._financialContext(userId);
    const prompt = [
      'Tu es un assistant FinTrace de pédagogie financière.',
      'Analyse uniquement les données agrégées ci-dessous. Ne donne pas de conseil juridique, fiscal, de crédit ou d’investissement.',
      'Réponds uniquement avec un JSON valide selon ce schéma :',
      '{"insights":[{"type":"spending|saving|budget|prediction|recommendation|alert","priority":"low|medium|high|critical","title":"string","description":"string","actionableSteps":["string"],"potentialSavings":number|null,"data":{}}]}',
      `Données financières utilisateur : ${JSON.stringify(context)}`,
    ].join('\n');
    return this._generate(prompt);
  }

  async analyzeESGForUser(userId) {
    this._configuration();
    const context = await this._financialContext(userId);
    const prompt = [
      'Tu es un assistant FinTrace de sensibilisation ESG.',
      'Produis des recommandations concrètes, prudentes et non financières. Ne déduis aucune information sensible.',
      'Réponds uniquement avec un JSON valide :',
      '{"esgScore":{"environmental":0,"social":0,"governance":0,"overall":0},"insights":["string"],"recommendations":["string"]}',
      `Données financières utilisateur : ${JSON.stringify(context)}`,
    ].join('\n');
    return this._generate(prompt);
  }

  async analyzeReceipt(image, mimeType = 'image/jpeg') {
    const { vertexAI, model } = this._getVertex();
    if (!Buffer.isBuffer(image) || image.length === 0) {
      throw new AppError('Image de reçu invalide.', 400, 'INVALID_RECEIPT');
    }
    try {
      const generativeModel = vertexAI.getGenerativeModel({
        model,
        generationConfig: { temperature: 0, maxOutputTokens: 512, responseMimeType: 'application/json' },
      });
      const prompt = 'Extrais le reçu au format JSON: {"merchant":"string|null","date":"ISO-8601|null","amount":number|null,"currency":"string|null","category":"string|null"}. Réponds uniquement avec du JSON.';
      const result = await generativeModel.generateContent([prompt, {
        inlineData: { data: image.toString('base64'), mimeType },
      }]);
      return this._parseJsonResponse((await result.response).text());
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Vertex AI receipt analysis failed', { message: error.message });
      throw new AppError('Le service IA est temporairement indisponible.', 502, 'AI_PROVIDER_FAILURE');
    }
  }
}

module.exports = new AIService();
module.exports.AIService = AIService;
