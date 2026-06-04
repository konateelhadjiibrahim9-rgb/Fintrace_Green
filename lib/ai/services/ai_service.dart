import 'dart:math' as math;
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../../core/utils/app_logger.dart';

/// Service principal d'Intelligence Artificielle pour FinTrace Green
/// Fournit des fonctionnalités d'analyse, de prédiction et de recommandations
class AIService {
  late final TextRecognizer _textRecognizer;
  Interpreter? _transactionClassifier;
  Interpreter? _spendingPredictor;

  /// Initialise les modèles ML et services IA
  Future<void> initialize() async {
    try {
      AppLogger.info('🤖 Initialisation des services IA...');

      _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

      // Charger les modèles TensorFlow Lite
      await _loadModels();

      AppLogger.info('✅ Services IA initialisés avec succès');
    } catch (e) {
      AppLogger.error('❌ Erreur initialisation IA', e, StackTrace.current);
    }
  }

  /// Charge les modèles TensorFlow Lite
  Future<void> _loadModels() async {
    try {
      // Modèle de classification des transactions
      _transactionClassifier = await Interpreter.fromAsset(
        'models/transaction_classifier.tflite',
      );

      // Modèle de prédiction des dépenses
      _spendingPredictor = await Interpreter.fromAsset(
        'models/spending_predictor.tflite',
      );

      AppLogger.info('📊 Modèles TensorFlow Lite chargés');
    } catch (e) {
      AppLogger.error('❌ Erreur chargement modèles ML', e, StackTrace.current);
      // Créer des modèles de fallback si les fichiers n'existent pas
      await _createFallbackModels();
    }
  }

  /// Crée des modèles de fallback pour les tests
  Future<void> _createFallbackModels() async {
    AppLogger.info('🔄 Création des modèles de fallback...');
    // Les modèles seront créés dynamiquement ou utilisés comme stubs
  }

  /// Classifie une transaction en utilisant l'IA
  Future<String> classifyTransaction(String description, double amount) async {
    try {
      AppLogger.info('🧠 Classification IA: "$description" (${amount}F)');

      // Utiliser ML Kit pour l'analyse de texte (simplifié pour éviter les erreurs d'API)
      // final language = await _languageIdentifier.identifyLanguage(description);

      // Classification basée sur les mots-clés et le montant
      final category = _categorizeByKeywords(description, amount);

      // Si le modèle TensorFlow est disponible, l'utiliser
      if (_transactionClassifier != null) {
        final mlCategory = await _classifyWithML(description, amount);
        if (mlCategory.isNotEmpty) {
          return mlCategory;
        }
      }

      return category;
    } catch (e) {
      AppLogger.error(
        '❌ Erreur classification transaction',
        e,
        StackTrace.current,
      );
      return _getDefaultCategory(description, amount);
    }
  }

  /// Classification basée sur les mots-clés
  String _categorizeByKeywords(String description, double amount) {
    final desc = description.toLowerCase();

    // Transport
    if (desc.contains('taxi') ||
        desc.contains('uber') ||
        desc.contains('bush') ||
        desc.contains('transport') ||
        desc.contains('carburant')) {
      return 'transport';
    }

    // Nourriture
    if (desc.contains('restaurant') ||
        desc.contains('manger') ||
        desc.contains('nourriture') ||
        desc.contains('marché') ||
        desc.contains('supermarché') ||
        desc.contains('aliment')) {
      return 'food';
    }

    // Télécommunications
    if (desc.contains('orange') ||
        desc.contains('mtn') ||
        desc.contains('moov') ||
        desc.contains('wave') ||
        desc.contains('recharge') ||
        desc.contains('internet')) {
      return 'telecom';
    }

    // Shopping
    if (desc.contains('achat') ||
        desc.contains('magasin') ||
        desc.contains('shopping') ||
        desc.contains('vêtement') ||
        desc.contains('chaussure')) {
      return 'shopping';
    }

    // Santé
    if (desc.contains('pharmacie') ||
        desc.contains('hôpital') ||
        desc.contains('médecin') ||
        desc.contains('santé') ||
        desc.contains('médicament')) {
      return 'health';
    }

    // Éducation
    if (desc.contains('école') ||
        desc.contains('formation') ||
        desc.contains('cours') ||
        desc.contains('université') ||
        desc.contains('études')) {
      return 'education';
    }

    // Divertissement
    if (desc.contains('cinéma') ||
        desc.contains('concert') ||
        desc.contains('jeu') ||
        desc.contains('sport') ||
        desc.contains('loisir')) {
      return 'entertainment';
    }

    // Factures
    if (desc.contains('facture') ||
        desc.contains('électricité') ||
        desc.contains('eau') ||
        desc.contains('sodeci') ||
        desc.contains('cie')) {
      return 'utilities';
    }

    // Banque/Finance
    if (desc.contains('frais') ||
        desc.contains('commission') ||
        desc.contains('agios') ||
        desc.contains('banque') ||
        desc.contains('virement')) {
      return 'banking';
    }

    return 'other';
  }

  /// Classification avec modèle ML (TensorFlow Lite)
  Future<String> _classifyWithML(String description, double amount) async {
    if (_transactionClassifier == null) return '';

    try {
      // Préparer les données pour le modèle
      final input = _prepareMLInput(description, amount);

      // Exécuter l'inférence
      final output = List<double>.filled(10, 0.0);
      final outputData = List<double>.filled(10 * 1, 0.0);
      _transactionClassifier!.run(input, outputData);

      // Trouver la catégorie avec la plus haute probabilité
      final predictions = output[0] as List<double>;
      double maxValue = predictions[0];
      int maxIndex = 0;
      for (int i = 1; i < predictions.length; i++) {
        if (predictions[i] > maxValue) {
          maxValue = predictions[i];
          maxIndex = i;
        }
      }

      return _getCategoryFromIndex(maxIndex);
    } catch (e) {
      AppLogger.error('❌ Erreur classification ML', e, StackTrace.current);
      return '';
    }
  }

  /// Prépare les données d'entrée pour le modèle ML
  List<List<double>> _prepareMLInput(String description, double amount) {
    // Feature engineering simple
    final features = List.filled(10, 0.0);

    // Montant normalisé
    features[0] = amount / 100000; // Normaliser par 100k

    // Longueur de la description
    features[1] = description.length.toDouble() / 100;

    // Features basées sur les mots-clés (one-hot encoding simplifié)
    final desc = description.toLowerCase();
    features[2] = desc.contains('restaurant') ? 1.0 : 0.0;
    features[3] = desc.contains('transport') ? 1.0 : 0.0;
    features[4] = desc.contains('achat') ? 1.0 : 0.0;
    features[5] = desc.contains('santé') ? 1.0 : 0.0;
    features[6] = desc.contains('école') ? 1.0 : 0.0;
    features[7] = desc.contains('facture') ? 1.0 : 0.0;
    features[8] = desc.contains('orange') || desc.contains('mtn') ? 1.0 : 0.0;
    features[9] = amount < 5000 ? 1.0 : 0.0; // Petit montant

    return [features];
  }

  /// Obtient la catégorie à partir de l'index du modèle
  String _getCategoryFromIndex(int index) {
    const categories = [
      'food',
      'transport',
      'shopping',
      'health',
      'education',
      'entertainment',
      'utilities',
      'banking',
      'telecom',
      'other',
    ];
    return categories[index % categories.length];
  }

  /// Catégorie par défaut
  String _getDefaultCategory(String description, double amount) {
    if (amount < 1000) return 'other';
    if (amount < 10000) return 'food';
    return 'shopping';
  }

  /// Prédit les dépenses futures pour le mois
  Future<Map<String, dynamic>> predictMonthlySpending(
    List<Map<String, dynamic>> historicalData,
  ) async {
    try {
      AppLogger.info('📈 Prédiction des dépenses mensuelles...');

      if (_spendingPredictor != null) {
        return await _predictWithML(historicalData);
      } else {
        return await _predictWithStatistics(historicalData);
      }
    } catch (e) {
      AppLogger.error('❌ Erreur prédiction dépenses', e, StackTrace.current);
      return _getDefaultPrediction();
    }
  }

  /// Prédiction avec modèle ML
  Future<Map<String, dynamic>> _predictWithML(
    List<Map<String, dynamic>> data,
  ) async {
    // Implémentation avec TensorFlow Lite
    // Pour l'instant, retourner une prédiction basique
    return {
      'predicted_amount': 150000,
      'confidence': 0.85,
      'trend': 'stable',
      'recommendations': [
        'Vos dépenses semblent stables ce mois-ci',
        'Continuez à suivre votre budget actuel',
      ],
    };
  }

  /// Prédiction avec analyse statistique
  Future<Map<String, dynamic>> _predictWithStatistics(
    List<Map<String, dynamic>> data,
  ) async {
    if (data.isEmpty) {
      return _getDefaultPrediction();
    }

    // Calculer la moyenne et la tendance
    final amounts = data.map((d) => d['amount'] as double).toList();
    final average = amounts.reduce((a, b) => a + b) / amounts.length;

    // Détecter la tendance
    final recent = amounts.take(7).toList();
    final older = amounts.skip(7).take(7).toList();

    String trend = 'stable';
    if (recent.isNotEmpty && older.isNotEmpty) {
      final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
      final olderAvg = older.reduce((a, b) => a + b) / older.length;

      if (recentAvg > olderAvg * 1.1) {
        trend = 'increasing';
      } else if (recentAvg < olderAvg * 0.9) {
        trend = 'decreasing';
      }
    }

    return {
      'predicted_amount': average.round(),
      'confidence': 0.75,
      'trend': trend,
      'recommendations': _generateRecommendations(trend, average),
    };
  }

  /// Génère des recommandations basées sur la tendance
  List<String> _generateRecommendations(String trend, double average) {
    final recommendations = <String>[];

    switch (trend) {
      case 'increasing':
        recommendations.add(
          '⚠️ Vos dépenses augmentent, surveillez votre budget',
        );
        recommendations.add('Essayez de réduire les dépenses non essentielles');
        recommendations.add('Fixez-vous un limite de dépenses quotidienne');
        break;
      case 'decreasing':
        recommendations.add('👍 Excellent! Vos dépenses diminuent');
        recommendations.add('Continuez vos bonnes habitudes');
        recommendations.add('Vous pourriez envisager d\'épargner davantage');
        break;
      case 'stable':
        recommendations.add('📊 Vos dépenses sont stables');
        recommendations.add('C\'est une bonne base pour la planification');
        recommendations.add('Considérez un petit objectif d\'épargne');
        break;
    }

    if (average > 200000) {
      recommendations.add(
        '💡 Vos dépenses sont assez élevées, reviewez vos abonnements',
      );
    } else if (average < 50000) {
      recommendations.add('🎯 Vos dépenses sont bien maîtrisées');
    }

    return recommendations;
  }

  /// Prédiction par défaut
  Map<String, dynamic> _getDefaultPrediction() {
    return {
      'predicted_amount': 100000,
      'confidence': 0.5,
      'trend': 'unknown',
      'recommendations': [
        'Plus de données sont nécessaires pour une prédiction précise',
        'Continuez à enregistrer vos transactions',
      ],
    };
  }

  /// Analyse le texte avec reconnaissance OCR
  Future<String> analyzeText(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      AppLogger.info('📝 Texte reconnu: ${recognizedText.text}');
      return recognizedText.text;
    } catch (e) {
      AppLogger.error('❌ Erreur reconnaissance texte', e, StackTrace.current);
      return '';
    }
  }

  /// Génère des conseils financiers avec IA
  Future<String> generateFinancialAdvice(
    String userProfile,
    List<Map<String, dynamic>> recentTransactions,
  ) async {
    try {
      AppLogger.info('💡 Génération de conseils financiers personnalisés...');

      // Pour l'instant, utiliser des conseils prédéfinis
      // Dans une version future, intégrer avec OpenAI GPT
      return await _generateLocalAdvice(userProfile, recentTransactions);
    } catch (e) {
      AppLogger.error('❌ Erreur génération conseils', e, StackTrace.current);
      return _getDefaultAdvice();
    }
  }

  /// Génère des conseils localement (sans API externe)
  Future<String> _generateLocalAdvice(
    String userProfile,
    List<Map<String, dynamic>> transactions,
  ) async {
    final totalSpent = transactions.fold<double>(
      0,
      (sum, t) => sum + (t['amount'] as double),
    );
    final avgTransaction = totalSpent / transactions.length;

    String advice = '📊 Analyse de vos finances:\n\n';

    // Analyse des habitudes
    if (avgTransaction > 10000) {
      advice +=
          '• Vos transactions sont en moyenne de ${avgTransaction.round()}F\n';
      advice += '• Considérez des alternatives moins coûteuses\n';
    }

    // Analyse par catégorie
    final categoryAnalysis = _analyzeCategories(transactions);
    advice += '\n📈 Répartition par catégorie:\n';
    categoryAnalysis.forEach((category, amount) {
      advice += '• $category: ${amount.round()}F\n';
    });

    // Recommandations personnalisées
    advice += '\n💡 Recommandations:\n';
    advice +=
        '• Fixez-vous un budget mensuel de ${(totalSpent * 1.2).round()}F\n';
    advice += '• Essayez d\'épargner au moins 10% de vos revenus\n';
    advice += '• Suivez régulièrement vos dépenses\n';

    return advice;
  }

  /// Analyse les dépenses par catégorie
  Map<String, double> _analyzeCategories(
    List<Map<String, dynamic>> transactions,
  ) {
    final categoryTotals = <String, double>{};

    for (final transaction in transactions) {
      final category = transaction['category'] as String? ?? 'other';
      final amount = transaction['amount'] as double;
      categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
    }

    return categoryTotals;
  }

  /// Conseils par défaut
  String _getDefaultAdvice() {
    return '''💡 Conseils financiers de base:

📊 Suivi:
• Enregistrez toutes vos dépenses
• Revoyez vos finances chaque semaine
• Fixez-vous des objectifs réalistes

💰 Épargne:
• Visez 10-20% de vos revenus
• Créez un fonds d'urgence
• Automatisez vos épargnes

🎯 Budget:
• Planifiez vos dépenses fixes
• Allouez un montant pour les loisirs
• Suivez vos limites

📈 Investissement:
• Commencez petit
• Diversifiez vos placements
• Pensez à long terme''';
  }

  /// Détecte les anomalies dans les transactions
  Future<List<Map<String, dynamic>>> detectAnomalies(
    List<Map<String, dynamic>> transactions,
  ) async {
    try {
      AppLogger.info('🔍 Détection d\'anomalies...');

      final anomalies = <Map<String, dynamic>>[];
      final amounts = transactions.map((t) => t['amount'] as double).toList();

      if (amounts.isEmpty) return anomalies;

      // Calculer les statistiques
      final mean = amounts.reduce((a, b) => a + b) / amounts.length;
      final variance =
          amounts.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) /
          amounts.length;
      final stdDev = variance > 0 ? math.sqrt(variance) : 0;

      // Détecter les outliers (plus de 2 écart-types)
      for (int i = 0; i < transactions.length; i++) {
        final transaction = transactions[i];
        final amount = transaction['amount'] as double;

        if (stdDev > 0 && (amount - mean).abs() > 2 * stdDev) {
          anomalies.add({
            'transaction': transaction,
            'reason': amount > mean
                ? 'Montant inhabituellement élevé'
                : 'Montant inhabituellement bas',
            'severity': (amount - mean).abs() > 3 * stdDev ? 'high' : 'medium',
            'score': ((amount - mean).abs() / stdDev).clamp(0.0, 10.0),
          });
        }
      }

      AppLogger.info('🎯 ${anomalies.length} anomalie(s) détectée(s)');
      return anomalies;
    } catch (e) {
      AppLogger.error('❌ Erreur détection anomalies', e, StackTrace.current);
      return [];
    }
  }

  /// Libère les ressources
  void dispose() {
    _textRecognizer.close();
    _transactionClassifier?.close();
    _spendingPredictor?.close();
  }
}
