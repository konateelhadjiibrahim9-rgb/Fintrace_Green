import '../../core/utils/app_logger.dart';
import 'ai_recommendation_service.dart';
import 'dart:math' as math;

/// Pipeline de traitement des données transactionnelles pour l'inférence TFLite
/// Normalise les données, prépare les vecteurs d'entrée et post-traite les résultats
class TransactionPipeline {
  static final TransactionPipeline _instance = TransactionPipeline._internal();
  factory TransactionPipeline() => _instance;
  TransactionPipeline._internal();

  final AiRecommendationService _aiService = AiRecommendationService();

  /// Catégories de transactions pour l'encodage one-hot
  static const List<String> categories = [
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

  /// Normalise le montant d'une transaction (log scale)
  double normalizeAmount(double amount) {
    if (amount <= 0) return 0.0;
    return math.log(amount + 1) / math.log(10000); // Normalisation 0-1
  }

  /// Encode la catégorie en one-hot
  List<double> encodeCategory(String category) {
    final encoded = List<double>.filled(categories.length, 0.0);
    final index = categories.indexOf(category);
    if (index >= 0) {
      encoded[index] = 1.0;
    }
    return encoded;
  }

  /// Prépare le vecteur d'entrée pour l'inférence TFLite
  /// Combine le montant normalisé et la catégorie encodée
  List<double> prepareInputVector(Map<String, dynamic> transaction) {
    try {
      final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
      final category = transaction['category'] as String? ?? 'Autres';

      // Normaliser le montant
      final normalizedAmount = normalizeAmount(amount);

      // Encoder la catégorie
      final encodedCategory = encodeCategory(category);

      // Combiner les features
      final inputVector = <double>[normalizedAmount, ...encodedCategory];

      AppLogger.info('📊 Vecteur d\'entrée préparé: ${inputVector.length} features');
      return inputVector;
    } catch (e) {
      AppLogger.error('❌ Erreur préparation vecteur d\'entrée: $e');
      return List<double>.filled(categories.length + 1, 0.0);
    }
  }

  /// Traite une transaction complète
  /// - Normalise les données
  /// - Effectue l'inférence
  /// - Calcule le score ESG
  /// - Génère des recommandations
  Future<Map<String, dynamic>> processTransaction(Map<String, dynamic> transaction) async {
    try {
      AppLogger.info('🔄 Traitement transaction pipeline');

      // 1. Préparer le vecteur d'entrée
      final inputVector = prepareInputVector(transaction);

      // 2. Classifier la transaction
      final category = await _aiService.classifyTransaction(transaction);

      // 3. Analyser la transaction
      final analysis = await _aiService.analyzeTransaction(transaction);

      // 4. Calculer le score ESG
      final userId = transaction['userId'] as String?;
      double esgScore = 50.0;
      if (userId != null) {
        esgScore = await _aiService.calculateEsgScore(userId);
      }

      // 5. Générer des recommandations
      final recommendations = await _aiService.generateRecommendations(esgScore);

      // 6. Mettre à jour le score ESG si userId est disponible
      if (userId != null) {
        await _aiService.updateUserEsgScore(userId, esgScore);
      }

      final result = {
        'transactionId': transaction['id'],
        'category': category,
        'esgScore': esgScore,
        'analysis': analysis,
        'recommendations': recommendations,
        'inputVector': inputVector,
        'processedAt': DateTime.now().toIso8601String(),
      };

      AppLogger.info('✅ Transaction traitée avec succès');
      return result;
    } catch (e) {
      AppLogger.error('❌ Erreur traitement transaction: $e');
      return {
        'error': e.toString(),
        'processedAt': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Traite un lot de transactions (batch processing)
  Future<List<Map<String, dynamic>>> processBatch(List<Map<String, dynamic>> transactions) async {
    AppLogger.info('🔄 Traitement batch de ${transactions.length} transactions');

    final results = <Map<String, dynamic>>[];
    for (final transaction in transactions) {
      final result = await processTransaction(transaction);
      results.add(result);
    }

    AppLogger.info('✅ Batch traité: ${results.length} résultats');
    return results;
  }

  /// Calcule les métriques d'impact ESG pour une période
  Future<Map<String, dynamic>> calculateEsgMetrics(String userId, DateTime startDate, DateTime endDate) async {
    try {
      AppLogger.info('📊 Calcul métriques ESG pour période $startDate - $endDate');

      // Pour l'instant, une implémentation simplifiée
      final esgScore = await _aiService.calculateEsgScore(userId);
      final recommendations = await _aiService.generateRecommendations(esgScore);

      final metrics = {
        'userId': userId,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'esgScore': esgScore,
        'carbonScore': esgScore * 0.4,
        'socialScore': esgScore * 0.3,
        'governanceScore': esgScore * 0.3,
        'recommendations': recommendations,
        'calculatedAt': DateTime.now().toIso8601String(),
      };

      AppLogger.info('✅ Métriques ESG calculées');
      return metrics;
    } catch (e) {
      AppLogger.error('❌ Erreur calcul métriques ESG: $e');
      return {
        'error': e.toString(),
        'calculatedAt': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Valide la structure des données transactionnelles
  bool validateTransaction(Map<String, dynamic> transaction) {
    final requiredFields = ['id', 'amount', 'category'];
    for (final field in requiredFields) {
      if (!transaction.containsKey(field)) {
        AppLogger.warning('⚠️ Champ manquant: $field');
        return false;
      }
    }

    final amount = transaction['amount'];
    if (amount == null || (amount is num && amount <= 0)) {
      AppLogger.warning('⚠️ Montant invalide: $amount');
      return false;
    }

    return true;
  }

  /// Nettoie et normalise les données transactionnelles
  Map<String, dynamic> cleanTransaction(Map<String, dynamic> transaction) {
    final cleaned = Map<String, dynamic>.from(transaction);

    // Normaliser la catégorie
    if (cleaned['category'] is String) {
      final category = cleaned['category'] as String;
      cleaned['category'] = _normalizeCategory(category);
    }

    // S'assurer que le montant est un nombre
    if (cleaned['amount'] is num) {
      cleaned['amount'] = (cleaned['amount'] as num).toDouble();
    }

    return cleaned;
  }

  /// Normalise le nom de la catégorie
  String _normalizeCategory(String category) {
    // Mettre la première lettre en majuscule
    final normalized = category.trim();
    if (normalized.isEmpty) return 'Autres';
    
    return normalized[0].toUpperCase() + normalized.substring(1).toLowerCase();
  }
}
