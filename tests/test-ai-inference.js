const AppLogger = require('./src/utils/logger');

/**
 * Script de test pour l'inférence IA (simulation)
 * Teste le pipeline de traitement des transactions et la génération de recommandations
 */

// Simulation du service IA
class AiRecommendationService {
  constructor() {
    this.categories = [
      'Transport',
      'Alimentation',
      'Énergie',
      'Shopping',
      'Logement',
      'Santé',
      'Éducation',
      'Divertissement',
      'Voyage',
      'Autres'
    ];
  }

  // Normalise le montant (log scale)
  normalizeAmount(amount) {
    if (amount <= 0) return 0;
    return Math.log(amount + 1) / Math.log(10000);
  }

  // Encode la catégorie en one-hot
  encodeCategory(category) {
    const encoded = new Array(this.categories.length).fill(0);
    const index = this.categories.indexOf(category);
    if (index >= 0) {
      encoded[index] = 1;
    }
    return encoded;
  }

  // Prépare le vecteur d'entrée
  prepareInputVector(transaction) {
    const amount = transaction.amount || 0;
    const category = transaction.category || 'Autres';

    const normalizedAmount = this.normalizeAmount(amount);
    const encodedCategory = this.encodeCategory(category);

    return [normalizedAmount, ...encodedCategory];
  }

  // Classe une transaction
  classifyTransaction(transaction) {
    const category = transaction.category || 'Autres';
    return category; // Pour l'instant, retourne la catégorie originale
  }

  // Calcule le facteur d'impact
  getImpactFactor(category) {
    const impactFactors = {
      'Transport': 0.3,
      'Alimentation': 0.5,
      'Énergie': 0.4,
      'Shopping': 0.6,
      'Logement': 0.7,
      'Santé': 0.8,
      'Éducation': 0.9,
      'Divertissement': 0.5,
      'Voyage': 0.2,
      'Autres': 0.5,
    };
    return impactFactors[category] || 0.5;
  }

  // Analyse une transaction
  analyzeTransaction(transaction) {
    const category = this.classifyTransaction(transaction);
    const amount = transaction.amount || 0;
    const impactFactor = this.getImpactFactor(category);
    const impact = amount * impactFactor;

    const advice = this.generateAdvice(category, impact);

    return {
      category,
      impact,
      advice,
      timestamp: new Date().toISOString(),
    };
  }

  // Génère un conseil
  generateAdvice(category, impact) {
    const adviceMap = {
      'Transport': '🚲 Privilégiez le vélo ou les transports en commun pour réduire votre empreinte carbone.',
      'Alimentation': '🥗 Choisissez des produits locaux et de saison pour réduire l\'impact environnemental.',
      'Énergie': '💡 Éteignez les appareils en veille et utilisez des ampoules LED pour économiser l\'énergie.',
      'Shopping': '♻️ Privilégiez les produits durables et évitez le suremballage.',
      'Logement': '🏠 Optimisez votre chauffage/climatisation pour réduire la consommation énergétique.',
      'Santé': '💊 Privilégiez les médicaments génériques et les produits éthiques.',
      'Éducation': '📚 Investissez dans votre éducation est un excellent choix durable.',
      'Divertissement': '🎭 Choisissez des divertissements locaux pour réduire votre empreinte carbone.',
      'Voyage': '✈️ Compensez vos émissions de carbone ou privilégiez les destinations proches.',
    };
    return adviceMap[category] || '🌱 Continuez à faire des choix écologiques.';
  }

  // Génère des recommandations basées sur le score ESG
  generateRecommendations(esgScore) {
    const recommendations = [];

    if (esgScore < 30) {
      recommendations.push('⚠️ Votre impact environnemental est élevé. Considérez les transports en commun.');
      recommendations.push('🌱 Réduisez votre consommation d\'énergie en éteignant les appareils en veille.');
      recommendations.push('♻️ Privilégiez les produits locaux et de saison.');
    } else if (esgScore < 50) {
      recommendations.push('📈 Vous progressez ! Continuez à privilégier les transports écologiques.');
      recommendations.push('🥗 Optez pour une alimentation plus locale et bio.');
      recommendations.push('💡 Pensez à éteindre les lumières inutiles.');
    } else if (esgScore < 70) {
      recommendations.push('👍 Bon score ! Maintenez vos habitudes écologiques.');
      recommendations.push('🚴 Continuez à utiliser le vélo ou les transports en commun.');
      recommendations.push('🛒 Réduisez le plastique en utilisant des sacs réutilisables.');
    } else {
      recommendations.push('🌟 Excellent score ESG ! Vous êtes un modèle de durabilité.');
      recommendations.push('🏆 Partagez vos bonnes pratiques avec votre entourage.');
      recommendations.push('📚 Continuez à vous informer sur l\'écologie.');
    }

    return recommendations;
  }
}

// Pipeline de traitement
class TransactionPipeline {
  constructor() {
    this.aiService = new AiRecommendationService();
  }

  // Traite une transaction
  async processTransaction(transaction) {
    try {
      AppLogger.info('🔄 Traitement transaction pipeline');

      // Préparer le vecteur d'entrée
      const inputVector = this.aiService.prepareInputVector(transaction);

      // Classifier la transaction
      const category = this.aiService.classifyTransaction(transaction);

      // Analyser la transaction
      const analysis = this.aiService.analyzeTransaction(transaction);

      // Score ESG simulé
      const esgScore = 55.0;

      // Générer des recommandations
      const recommendations = this.aiService.generateRecommendations(esgScore);

      const result = {
        transactionId: transaction.id,
        category,
        esgScore,
        analysis,
        recommendations,
        inputVector,
        processedAt: new Date().toISOString(),
      };

      AppLogger.info('✅ Transaction traitée avec succès');
      return result;
    } catch (error) {
      AppLogger.error(`❌ Erreur traitement transaction: ${error.message}`);
      return {
        error: error.message,
        processedAt: new Date().toISOString(),
      };
    }
  }
}

// Test principal
async function main() {
  AppLogger.info('🧪 Test d\'inférence IA (Backend)');
  AppLogger.info('================================');

  const pipeline = new TransactionPipeline();

  // Transaction de test
  const testTransaction = {
    id: 'test-transaction-backend-001',
    userId: 'test-user-backend-001',
    amount: 5000.0,
    category: 'Transport',
    date: new Date().toISOString(),
    description: 'Ticket de bus',
  };

  AppLogger.info('📝 Transaction de test:');
  AppLogger.info(`   - ID: ${testTransaction.id}`);
  AppLogger.info(`   - Montant: ${testTransaction.amount} FCFA`);
  AppLogger.info(`   - Catégorie: ${testTransaction.category}`);
  AppLogger.info(`   - Description: ${testTransaction.description}`);

  // Traiter la transaction
  AppLogger.info('\n🔄 Traitement transaction complet:');
  const result = await pipeline.processTransaction(testTransaction);

  AppLogger.info(`   - Transaction ID: ${result.transactionId}`);
  AppLogger.info(`   - Catégorie: ${result.category}`);
  AppLogger.info(`   - Score ESG: ${result.esgScore}`);
  AppLogger.info(`   - Impact: ${result.analysis.impact}`);
  AppLogger.info(`   - Conseil: ${result.analysis.advice}`);
  AppLogger.info(`   - Recommandations: ${result.recommendations.length}`);
  
  result.recommendations.forEach((rec, index) => {
    AppLogger.info(`   ${index + 1}. ${rec}`);
  });

  AppLogger.info(`   - Vecteur d\'entrée: ${result.inputVector.length} features`);
  AppLogger.info(`   - Montant normalisé: ${result.inputVector[0].toFixed(4)}`);

  AppLogger.info('\n✅ Test d\'inférence IA terminé avec succès');
  AppLogger.info('================================');
}

main().then(() => {
  process.exit(0);
}).catch((error) => {
  AppLogger.error(`❌ Erreur: ${error.message}`);
  process.exit(1);
});
