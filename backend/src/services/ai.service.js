const { VertexAI } = require('@google-cloud/vertexai');
const logger = require('../utils/logger');
const { getDb } = require('../config/firebase');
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
const { AppError } = require('../middleware/errorHandler');

function withTimeout(promise, timeoutMs, operation) {
  let timeout;
  const timeoutPromise = new Promise((resolve, reject) => {
    timeout = setTimeout(() => reject(new AppError(
      `Délai dépassé pour ${operation}`,
      504,
      'AI_TIMEOUT',
    )), timeoutMs);
  });
  return Promise.race([promise, timeoutPromise]).finally(() => clearTimeout(timeout));
}

async function generateText(model, content, operation) {
  const timeoutMs = Number.parseInt(process.env.VERTEX_AI_TIMEOUT_MS, 10) || 30000;
  return withTimeout((async () => {
    const result = await model.generateContent(content);
    const response = await result.response;
    return response.text();
  })(), timeoutMs, operation);
}

/**
 * Service d'analyse IA pour FinTrace
 * Utilise Vertex AI pour l'analyse ESG et budgétaire
 */
class AIService {
  constructor({ vertexFactory = null, dbFactory = null } = {}) {
    this._vertexFactory = vertexFactory;
    this._dbFactory = dbFactory;
    this.vertexAI = null;
    this.initialized = false;
  }

  /**
   * Initialise le client Vertex AI
   */
  initialize() {
    try {
      const projectId = process.env.FIREBASE_PROJECT_ID || 'fintrace-green-pro';
      const location = process.env.VERTEX_AI_LOCATION || 'us-central1';
      
      this.vertexAI = new VertexAI({
        project: projectId,
        location: location,
      });
      
      this.initialized = true;
      logger.info('Vertex AI initialisé avec succès');
    } catch (error) {
      logger.error('Erreur initialisation Vertex AI:', error.message);
      this.initialized = false;
    }
  }

  /**
   * Analyse les transactions pour générer un score ESG
   * @param {Array} transactions - Liste des transactions
   * @returns {Promise<Object>} Score ESG et recommandations
   */
  async analyzeESG(transactions) {
    if (!this.initialized) {
      this.initialize();
    }

    if (!this.initialized) {
      throw new AppError('Vertex AI non initialisé', 503, 'AI_UNAVAILABLE');
    }

    try {
      const model = this.vertexAI.getGenerativeModel({
        model: 'gemini-1.5-pro',
      });

      const prompt = this.buildESGAnalysisPrompt(transactions);
      
      const text = await generateText(model, prompt, 'analyse ESG');

      // Parser la réponse JSON
      const analysis = this.parseAIResponse(text);
      
      logger.info('Analyse ESG générée avec succès');
      return analysis;
    } catch (error) {
      logger.error('Erreur analyse ESG:', error.message);
      if (error.code === 'AI_TIMEOUT') throw error;
      throw new AppError('Erreur lors de l’analyse ESG', 502, 'AI_PROVIDER_ERROR');
    }
  }

  /**
   * Analyse les dépenses pour générer des recommandations budgétaires
   * @param {Array} transactions - Liste des transactions
   * @param {Object} budget - Budget actuel
   * @returns {Promise<Object>} Recommandations budgétaires
   */
  async analyzeBudget(transactions, budget) {
    if (!this.initialized) {
      this.initialize();
    }

    if (!this.initialized) {
      throw new AppError('Vertex AI non initialisé', 503, 'AI_UNAVAILABLE');
    }

    try {
      const model = this.vertexAI.getGenerativeModel({
        model: 'gemini-1.5-pro',
      });

      const prompt = this.buildBudgetAnalysisPrompt(transactions, budget);
      
      const text = await generateText(model, prompt, 'analyse budgétaire');

      const analysis = this.parseAIResponse(text);
      
      logger.info('Analyse budgétaire générée avec succès');
      return analysis;
    } catch (error) {
      logger.error('Erreur analyse budgétaire:', error.message);
      if (error.code === 'AI_TIMEOUT') throw error;
      throw new AppError('Erreur lors de l’analyse budgétaire', 502, 'AI_PROVIDER_ERROR');
    }
  }

  /**
   * Analyse un reçu ou une facture (multimodal)
   * @param {Buffer} image - Image du reçu/facture
   * @returns {Promise<Object>} Données extraites du reçu
   */
  async analyzeReceipt(image, mimeType) {
    if (!this.initialized) {
      this.initialize();
    }

    if (!this.initialized) {
      throw new AppError('Vertex AI non initialisé', 503, 'AI_UNAVAILABLE');
    }

    try {
      const model = this.vertexAI.getGenerativeModel({
        model: 'gemini-1.5-pro-vision',
      });

      const prompt = `
        Analyse cette image de reçu/facture et extrait les informations suivantes au format JSON:
        {
          "merchant": "nom du commerçant",
          "date": "date de la transaction",
          "amount": "montant total",
          "currency": "devise",
          "items": [
            {
              "name": "nom de l'article",
              "quantity": "quantité",
              "price": "prix unitaire"
            }
          ],
          "category": "catégorie de dépense"
        }
      `;

      const imagePart = {
        inlineData: {
          data: image.toString('base64'),
          mimeType,
        },
      };

      const text = await generateText(model, [prompt, imagePart], 'analyse du reçu');

      const receiptData = this.parseAIResponse(text);
      
      logger.info('Reçu analysé avec succès');
      return receiptData;
    } catch (error) {
      logger.error('Erreur analyse reçu:', error.message);
      if (error.code === 'AI_TIMEOUT') throw error;
      throw new AppError('Erreur lors de l’analyse du reçu', 502, 'AI_PROVIDER_ERROR');
    }
  }

  /**
   * Construit le prompt pour l'analyse ESG
   */
  buildESGAnalysisPrompt(transactions) {
    const transactionsData = JSON.stringify(transactions, null, 2);

    return `
      Analyse les transactions suivantes uniquement et génère un score ESG (Environnemental, Social, Gouvernance). Ne déduis aucune donnée de profil personnel absente des transactions.
      
      Transactions:
      ${transactionsData}
      
      Fournis la réponse au format JSON:
      {
        "esgScore": {
          "environmental": 0-100,
          "social": 0-100,
          "governance": 0-100,
          "overall": 0-100
        },
        "insights": [
          "insight 1",
          "insight 2"
        ],
        "recommendations": [
          "recommandation 1",
          "recommandation 2"
        ],
        "categories": {
          "category1": {
            "score": 0-100,
            "impact": "positive/negative/neutral"
          }
        }
      }
    `;
  }

  /**
   * Construit le prompt pour l'analyse budgétaire
   */
  buildBudgetAnalysisPrompt(transactions, budget) {
    const transactionsData = JSON.stringify(transactions, null, 2);
    const budgetData = JSON.stringify(budget, null, 2);

    return `
      Analyse les dépenses suivantes par rapport au budget et fournis des recommandations.
      
      Transactions:
      ${transactionsData}
      
      Budget:
      ${budgetData}
      
      Fournis la réponse au format JSON:
      {
        "budgetHealth": "excellent/good/warning/critical",
        "spendingByCategory": {
          "category1": {
            "spent": montant,
            "budgeted": montant,
            "percentage": pourcentage,
            "status": "under/on/over"
          }
        },
        "recommendations": [
          "recommandation 1",
          "recommandation 2"
        ],
        "potentialSavings": montant,
        "riskFactors": [
          "facteur de risque 1"
        ]
      }
    `;
  }

  /**
   * Parse la réponse de l'IA pour extraire le JSON
   */
  parseAIResponse(text) {
    try {
      // Extraire le JSON de la réponse
      const jsonMatch = text.match(/\{[\s\S]*\}/);
      if (jsonMatch) {
        return JSON.parse(jsonMatch[0]);
      }
      throw new Error('JSON non trouvé dans la réponse');
    } catch (error) {
      logger.error('Erreur parsing réponse IA:', error.message);
      throw new Error('Erreur lors du parsing de la réponse IA');
    }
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
      const factory = this._vertexFactory || ((options) => new VertexAI(options));
      this.vertexAI = factory({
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
    const dbFactory = this._dbFactory || getDb;
    const db = dbFactory();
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
      'Réponds uniquement avec un JSON valide selon ce schéma :',
      '{"esgScore":{"environmental":0,"social":0,"governance":0,"overall":0},"insights":["string"],"recommendations":["string"]}',
      `Données financières utilisateur : ${JSON.stringify(context)}`,
    ].join('\n');
    return this._generate(prompt);
  }
}

module.exports = new AIService();
module.exports.AIService = AIService;
