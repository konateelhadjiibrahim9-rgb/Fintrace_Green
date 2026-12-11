const { VertexAI } = require('@google-cloud/vertexai');
const logger = require('../utils/logger');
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
  constructor() {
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
   * @param {Object} userProfile - Profil utilisateur
   * @returns {Promise<Object>} Score ESG et recommandations
   */
  async analyzeESG(transactions, userProfile) {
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

      const prompt = this.buildESGAnalysisPrompt(transactions, userProfile);
      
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
  buildESGAnalysisPrompt(transactions, userProfile) {
    const transactionsData = JSON.stringify(transactions, null, 2);
    const profileData = JSON.stringify(userProfile, null, 2);

    return `
      Analyse les transactions suivantes et génère un score ESG (Environnemental, Social, Gouvernance) pour cet utilisateur.
      
      Transactions:
      ${transactionsData}
      
      Profil utilisateur:
      ${profileData}
      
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
}

module.exports = new AIService();
