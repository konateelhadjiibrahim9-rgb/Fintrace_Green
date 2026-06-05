import '../../core/utils/app_logger.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;

/// Service de recommandations IA basé sur TensorFlow Lite
/// Analyse les transactions pour générer des conseils ESG personnalisés
class AiRecommendationService {
  static final AiRecommendationService _instance = AiRecommendationService._internal();
  factory AiRecommendationService() => _instance;
  AiRecommendationService._internal();

  Interpreter? _classifier;
  Interpreter? _esgPredictor;
  List<String>? _labels;
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Initialise les modèles TFLite
  Future<void> initialize() async {
    try {
      AppLogger.info('🤖 Initialisation service IA TFLite');

      // Charger le modèle de classification des transactions
      // Note: Pour l'instant, nous utilisons une implémentation simulée
      // car le modèle .tflite n'est pas encore entraîné
      _classifier = null; // Sera chargé depuis assets/models/transaction_classifier.tflite
      
      // Charger les labels
      _labels = [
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

      _isInitialized = true;
      AppLogger.info('✅ Service IA TFLite initialisé');
    } catch (e) {
      AppLogger.error('❌ Erreur initialisation IA TFLite: $e');
      _isInitialized = false;
    }
  }

  /// Classe une transaction (catégorie ESG)
  /// Pour l'instant, utilise une règle basée sur le montant et la catégorie
  Future<String> classifyTransaction(Map<String, dynamic> transaction) async {
    try {
      final category = transaction['category'] as String? ?? 'Autres';
      final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;

      // Classification basée sur des règles (sera remplacée par TFLite)
      String esgCategory = _classifyByRules(category, amount);
      
      AppLogger.info('🏷️ Transaction classifiée: $category -> $esgCategory');
      return esgCategory;
    } catch (e) {
      AppLogger.error('❌ Erreur classification transaction: $e');
      return 'Autres';
    }
  }

  /// Classification basée sur des règles (temporaire)
  String _classifyByRules(String category, double amount) {
    // Impact ESG par catégorie
    final impactMap = {
      'Transport': 'Transport',
      'Alimentation': 'Alimentation',
      'Énergie': 'Énergie',
      'Shopping': 'Shopping',
      'Logement': 'Logement',
      'Santé': 'Santé',
      'Éducation': 'Éducation',
      'Divertissement': 'Divertissement',
      'Voyage': 'Voyage',
    };

    return impactMap[category] ?? 'Autres';
  }

  /// Calcule le score ESG d'un utilisateur
  Future<double> calculateEsgScore(String userId) async {
    try {
      AppLogger.info('📊 Calcul score ESG pour utilisateur $userId');

      // Récupérer les transactions des 30 derniers jours
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .where('date', isGreaterThanOrEqualTo: thirtyDaysAgo)
          .get();

      final transactions = snapshot.docs.map((doc) => doc.data()).toList();

      if (transactions.isEmpty) {
        AppLogger.info('⚠️ Aucune transaction trouvée, score par défaut: 50');
        return 50.0;
      }

      // Calculer l'impact par catégorie
      final categoryImpact = <String, double>{};
      for (final transaction in transactions) {
        final category = transaction['category'] as String? ?? 'Autres';
        final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
        categoryImpact[category] = (categoryImpact[category] ?? 0) + amount;
      }

      // Calculer le score ESG basé sur l'impact
      double totalScore = 0;
      double totalAmount = 0;

      categoryImpact.forEach((category, amount) {
        final impactFactor = _getImpactFactor(category);
        totalScore += amount * impactFactor;
        totalAmount += amount;
      });

      // Normaliser le score (0-100)
      final normalizedScore = totalAmount > 0 
          ? (totalScore / totalAmount) * 100 
          : 50.0;

      final finalScore = normalizedScore.clamp(0.0, 100.0);
      
      AppLogger.info('✅ Score ESG calculé: $finalScore');
      return finalScore;
    } catch (e) {
      AppLogger.error('❌ Erreur calcul score ESG: $e');
      return 50.0;
    }
  }

  /// Retourne le facteur d'impact ESG par catégorie
  double _getImpactFactor(String category) {
    final impactFactors = {
      'Transport': 0.3,      // Impact élevé
      'Alimentation': 0.5,   // Impact moyen
      'Énergie': 0.4,        // Impact variable
      'Shopping': 0.6,       // Impact moyen
      'Logement': 0.7,       // Impact variable
      'Santé': 0.8,          // Impact faible
      'Éducation': 0.9,     // Impact positif
      'Divertissement': 0.5, // Impact moyen
      'Voyage': 0.2,         // Impact élevé
      'Autres': 0.5,         // Impact moyen
    };

    return impactFactors[category] ?? 0.5;
  }

  /// Génère des recommandations basées sur le score ESG
  Future<List<String>> generateRecommendations(double esgScore) async {
    try {
      AppLogger.info('💡 Génération recommandations pour score ESG: $esgScore');

      final recommendations = <String>[];

      if (esgScore < 30) {
        recommendations.add('⚠️ Votre impact environnemental est élevé. Considérez les transports en commun.');
        recommendations.add('🌱 Réduisez votre consommation d\'énergie en éteignant les appareils en veille.');
        recommendations.add('♻️ Privilégiez les produits locaux et de saison.');
      } else if (esgScore < 50) {
        recommendations.add('📈 Vous progressez ! Continuez à privilégier les transports écologiques.');
        recommendations.add('🥗 Optez pour une alimentation plus locale et bio.');
        recommendations.add('💡 Pensez à éteindre les lumières inutiles.');
      } else if (esgScore < 70) {
        recommendations.add('👍 Bon score ! Maintenez vos habitudes écologiques.');
        recommendations.add('🚴 Continuez à utiliser le vélo ou les transports en commun.');
        recommendations.add('🛒 Réduisez le plastique en utilisant des sacs réutilisables.');
      } else {
        recommendations.add('🌟 Excellent score ESG ! Vous êtes un modèle de durabilité.');
        recommendations.add('🏆 Partagez vos bonnes pratiques avec votre entourage.');
        recommendations.add('📚 Continuez à vous informer sur l\'écologie.');
      }

      AppLogger.info('✅ ${recommendations.length} recommandations générées');
      return recommendations;
    } catch (e) {
      AppLogger.error('❌ Erreur génération recommandations: $e');
      return ['Erreur lors de la génération des recommandations'];
    }
  }

  /// Met à jour le score ESG de l'utilisateur dans Firestore
  Future<void> updateUserEsgScore(String userId, double score) async {
    try {
      AppLogger.info('📝 Mise à jour score ESG utilisateur $userId: $score');

      await _firestore.collection('users').doc(userId).update({
        'esgScore': {
          'total': score,
          'carbon': _calculateCarbonScore(score),
          'social': _calculateSocialScore(score),
          'governance': _calculateGovernanceScore(score),
        },
        'esgScoreUpdatedAt': FieldValue.serverTimestamp(),
      });

      AppLogger.info('✅ Score ESG mis à jour');
    } catch (e) {
      AppLogger.error('❌ Erreur mise à jour score ESG: $e');
    }
  }

  /// Calcule le score carbone (sous-score ESG)
  double _calculateCarbonScore(double totalScore) {
    // Pour l'instant, une approximation simple
    return totalScore * 0.4;
  }

  /// Calcule le score social (sous-score ESG)
  double _calculateSocialScore(double totalScore) {
    // Pour l'instant, une approximation simple
    return totalScore * 0.3;
  }

  /// Calcule le score de gouvernance (sous-score ESG)
  double _calculateGovernanceScore(double totalScore) {
    // Pour l'instant, une approximation simple
    return totalScore * 0.3;
  }

  /// Analyse une transaction et génère un conseil écologique
  Future<Map<String, dynamic>> analyzeTransaction(Map<String, dynamic> transaction) async {
    try {
      AppLogger.info('🔍 Analyse transaction pour conseil écologique');

      // Classifier la transaction
      final esgCategory = await classifyTransaction(transaction);
      
      // Calculer l'impact
      final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
      final impact = _getImpactFactor(esgCategory) * amount;

      // Générer un conseil
      final advice = _generateAdvice(esgCategory, impact);

      final result = {
        'category': esgCategory,
        'impact': impact,
        'advice': advice,
        'timestamp': DateTime.now().toIso8601String(),
      };

      AppLogger.info('✅ Analyse transaction terminée');
      return result;
    } catch (e) {
      AppLogger.error('❌ Erreur analyse transaction: $e');
      return {
        'category': 'Autres',
        'impact': 0,
        'advice': 'Erreur lors de l\'analyse',
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Génère un conseil écologique basé sur la catégorie et l'impact
  String _generateAdvice(String category, double impact) {
    final adviceMap = {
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

    return adviceMap[category] ?? '🌱 Continuez à faire des choix écologiques.';
  }

  /// Libère les ressources
  void dispose() {
    _classifier?.close();
    _esgPredictor?.close();
    _isInitialized = false;
  }
}
