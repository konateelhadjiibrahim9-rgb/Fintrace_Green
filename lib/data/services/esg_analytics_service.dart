import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../models/esg_score_model.dart';
import 'carbon_footprint_service.dart';

/// Service d'analyse ESG avancée
/// Fournit des insights, tendances et recommandations personnalisées
class ESGAnalyticsService {
  static final ESGAnalyticsService _instance = ESGAnalyticsService._internal();
  factory ESGAnalyticsService() => _instance;
  ESGAnalyticsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final CarbonFootprintService _carbonService = CarbonFootprintService();

  /// Obtenir les tendances ESG sur une période
  Future<ESGTrendAnalysis> getESGTrends(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      // Récupérer les transactions de la période
      final transactionsSnapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .where('date', isGreaterThanOrEqualTo: startDate)
          .where('date', isLessThanOrEqualTo: endDate)
          .orderBy('date')
          .get();

      final transactions = transactionsSnapshot.docs
          .map((doc) => TransactionModel.fromJson(doc.data()))
          .toList();

      // Calculer les tendances mensuelles
      final monthlyData = _calculateMonthlyESGData(transactions);

      // Calculer les tendances par catégorie
      final categoryTrends = _calculateCategoryTrends(transactions);

      // Identifier les améliorations et régressions
      final improvements = _identifyImprovements(monthlyData);
      final regressions = _identifyRegressions(monthlyData);

      return ESGTrendAnalysis(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        monthlyData: monthlyData,
        categoryTrends: categoryTrends,
        improvements: improvements,
        regressions: regressions,
        overallTrend: _calculateOverallTrend(monthlyData),
      );
    } catch (e) {
      AppLogger.error('Erreur lors de l\'analyse des tendances ESG', e);
      return ESGTrendAnalysis(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        monthlyData: {},
        categoryTrends: {},
        improvements: [],
        regressions: [],
        overallTrend: ESGLTrend.stable,
      );
    }
  }

  /// Comparer l'utilisateur avec des benchmarks
  Future<ESGBenchmarkComparison> compareWithBenchmarks(String userId) async {
    try {
      // Récupérer le score ESG actuel de l'utilisateur
      final userESGScore = await _carbonService.calculateESGScore(userId);

      // Récupérer les benchmarks (données globales anonymisées)
      final benchmarkSnapshot = await _firestore
          .collection('esg_benchmarks')
          .doc('global')
          .get();

      Map<String, double> benchmarkScores = {};
      if (benchmarkSnapshot.exists) {
        final data = benchmarkSnapshot.data() as Map<String, dynamic>;
        benchmarkScores = {
          'overall': (data['overall'] ?? 50).toDouble(),
          'environmental': (data['environmental'] ?? 50).toDouble(),
          'social': (data['social'] ?? 50).toDouble(),
          'governance': (data['governance'] ?? 50).toDouble(),
        };
      } else {
        // Valeurs par défaut si pas de benchmarks
        benchmarkScores = {
          'overall': 65.0,
          'environmental': 60.0,
          'social': 70.0,
          'governance': 65.0,
        };
      }

      // Calculer les percentiles
      final percentiles = await _calculatePercentiles(userId, userESGScore);

      return ESGBenchmarkComparison(
        userId: userId,
        userScore: userESGScore,
        benchmarkScores: benchmarkScores,
        percentiles: percentiles,
        strengths: _identifyStrengths(userESGScore, benchmarkScores),
        areasForImprovement: _identifyAreasForImprovement(
          userESGScore,
          benchmarkScores,
        ),
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      AppLogger.error('Erreur lors de la comparaison avec les benchmarks', e);
      rethrow;
    }
  }

  /// Générer des recommandations ESG personnalisées
  Future<List<ESGRecommendation>> generatePersonalizedRecommendations(
    String userId,
  ) async {
    try {
      final recommendations = <ESGRecommendation>[];

      // Analyser le score ESG actuel
      final esgScore = await _carbonService.calculateESGScore(userId);

      // Analyser les tendances récentes
      final now = DateTime.now();
      final threeMonthsAgo = now.subtract(const Duration(days: 90));
      final trends = await getESGTrends(userId, threeMonthsAgo, now);

      // Recommandations basées sur le score environnemental
      if (esgScore.environmentalScore < 60) {
        recommendations.add(
          ESGRecommendation(
            id: 'env_transport_alternatives',
            title: 'Adopter les transports alternatifs',
            description:
                'Remplacez 2 trajets voiture par semaine par le vélo ou les transports en commun',
            category: 'environmental',
            priority: RecommendationPriority.high,
            potentialImpact: 15.0,
            difficulty: 'medium',
            estimatedTime: '2-4 semaines',
            actionSteps: [
              'Identifier les trajets courts (<5km)',
              'Planifier les itinéraires vélo/bus',
              'Tester pendant 2 semaines',
            ],
          ),
        );

        recommendations.add(
          ESGRecommendation(
            id: 'env_alimentation_locale',
            title: 'Consommer plus local',
            description:
                'Augmentez de 20% votre consommation de produits locaux et de saison',
            category: 'environmental',
            priority: RecommendationPriority.medium,
            potentialImpact: 10.0,
            difficulty: 'easy',
            estimatedTime: '1-2 semaines',
            actionSteps: [
              'Repérer les marchés locaux',
              'Privilégier les produits sénégalais',
              'Adapter les recettes de saison',
            ],
          ),
        );
      }

      // Recommandations basées sur le score social
      if (esgScore.socialScore < 60) {
        recommendations.add(
          ESGRecommendation(
            id: 'social_entreprises_locales',
            title: 'Soutenir les entreprises locales',
            description:
                'Orientez 15% de vos dépenses vers des commerces de proximité',
            category: 'social',
            priority: RecommendationPriority.medium,
            potentialImpact: 12.0,
            difficulty: 'easy',
            estimatedTime: '1 semaine',
            actionSteps: [
              'Lister les commerces de proximité',
              'Définir un budget mensuel',
              'Suivre les dépenses locales',
            ],
          ),
        );
      }

      // Recommandations basées sur le score de gouvernance
      if (esgScore.governanceScore < 60) {
        recommendations.add(
          ESGRecommendation(
            id: 'gov_budget_tracking',
            title: 'Améliorer le suivi budgétaire',
            description:
                'Mettez en place un suivi hebdomadaire de vos dépenses par catégorie',
            category: 'governance',
            priority: RecommendationPriority.high,
            potentialImpact: 8.0,
            difficulty: 'easy',
            estimatedTime: '3-5 jours',
            actionSteps: [
              'Définir les catégories budgétaires',
              'Planifier 15min par semaine',
              'Analyser les tendances mensuelles',
            ],
          ),
        );
      }

      // Recommandations basées sur les tendances
      if (trends.overallTrend == ESGLTrend.decreasing) {
        recommendations.add(
          ESGRecommendation(
            id: 'trend_reversal',
            title: 'Inverser la tendance négative',
            description:
                'Votre impact ESG s\'dégrade. Focus sur les 3 actions prioritaires ce mois-ci',
            category: 'overall',
            priority: RecommendationPriority.urgent,
            potentialImpact: 20.0,
            difficulty: 'medium',
            estimatedTime: '1 mois',
            actionSteps: [
              'Choisir 1 action par catégorie ESG',
              'Suivre les progrès quotidiens',
              'Réévaluer après 30 jours',
            ],
          ),
        );
      }

      // Trier par priorité et impact potentiel
      recommendations.sort((a, b) {
        final priorityComparison = _comparePriority(b.priority, a.priority);
        if (priorityComparison != 0) return priorityComparison;
        return b.potentialImpact.compareTo(a.potentialImpact);
      });

      return recommendations.take(10).toList(); // Limiter à 10 recommandations
    } catch (e) {
      AppLogger.error('Erreur lors de la génération des recommandations', e);
      return [];
    }
  }

  /// Calculer les objectifs ESG personnalisés
  Future<List<ESGGoal>> calculatePersonalizedGoals(String userId) async {
    try {
      final goals = <ESGGoal>[];
      final esgScore = await _carbonService.calculateESGScore(userId);

      // Objectif de réduction carbone
      final carbonReductionGoal = ESGGoal(
        id: 'carbon_reduction_monthly',
        userId: userId,
        title: 'Réduire mon empreinte carbone',
        description: 'Réduire mon empreinte carbone mensuelle de 10%',
        type: ESGGoalType.carbonReduction,
        targetValue: esgScore.totalCarbonFootprint * 0.9, // 10% de réduction
        currentValue: esgScore.totalCarbonFootprint,
        startDate: DateTime.now(),
        targetDate: DateTime.now().add(const Duration(days: 30)),
        isCompleted: false,
        metadata: {
          'baseline': esgScore.totalCarbonFootprint,
          'reduction_percentage': 0.1,
          'category': 'environmental',
        },
      );
      goals.add(carbonReductionGoal);

      // Objectif de score ESG
      final scoreGoal = ESGGoal(
        id: 'esg_score_improvement',
        userId: userId,
        title: 'Améliorer mon score ESG global',
        description: 'Atteindre un score ESG de 75/100',
        type: ESGGoalType.esgScore,
        targetValue: 75.0,
        currentValue: esgScore.overallScore,
        startDate: DateTime.now(),
        targetDate: DateTime.now().add(const Duration(days: 90)),
        isCompleted: false,
        metadata: {
          'current_score': esgScore.overallScore,
          'target_score': 75.0,
          'timeframe_days': 90,
        },
      );
      goals.add(scoreGoal);

      // Objectif de dépenses durables
      final sustainableGoal = ESGGoal(
        id: 'sustainable_spending_ratio',
        userId: userId,
        title: 'Augmenter les dépenses durables',
        description: 'Atteindre 30% de dépenses dans des catégories durables',
        type: ESGGoalType.sustainableSpending,
        targetValue: 0.3, // 30%
        currentValue: await _calculateSustainableSpendingRatio(userId),
        startDate: DateTime.now(),
        targetDate: DateTime.now().add(const Duration(days: 60)),
        isCompleted: false,
        metadata: {
          'sustainable_categories': [
            'services_education',
            'services_sante',
            'alimentation_legumes',
          ],
          'target_ratio': 0.3,
        },
      );
      goals.add(sustainableGoal);

      // Objectif de consommation locale
      final localConsumptionGoal = ESGGoal(
        id: 'local_consumption_increase',
        userId: userId,
        title: 'Consommer plus local',
        description: 'Augmenter la part de produits locaux à 40%',
        type: ESGGoalType.localConsumption,
        targetValue: 0.4, // 40%
        currentValue: await _calculateLocalConsumptionRatio(userId),
        startDate: DateTime.now(),
        targetDate: DateTime.now().add(const Duration(days: 45)),
        isCompleted: false,
        metadata: {
          'local_products': ['fruits', 'légumes', 'céréales'],
          'target_ratio': 0.4,
        },
      );
      goals.add(localConsumptionGoal);

      return goals;
    } catch (e) {
      AppLogger.error('Erreur lors du calcul des objectifs personnalisés', e);
      return [];
    }
  }

  /// Mettre à jour les benchmarks globaux (appelé périodiquement)
  Future<void> updateGlobalBenchmarks() async {
    try {
      // Récupérer tous les scores ESG des utilisateurs (anonymisés)
      final allScoresSnapshot = await _firestore
          .collection('esg_scores')
          .where(
            'lastCalculated',
            isGreaterThan: DateTime.now().subtract(const Duration(days: 30)),
          )
          .get();

      if (allScoresSnapshot.docs.isEmpty) return;

      final scores = allScoresSnapshot.docs
          .map((doc) => ESGScore.fromFirestore(doc.data()))
          .toList();

      // Calculer les moyennes
      final overallAverage =
          scores.map((s) => s.overallScore).reduce((a, b) => a + b) /
          scores.length;
      final environmentalAverage =
          scores.map((s) => s.environmentalScore).reduce((a, b) => a + b) /
          scores.length;
      final socialAverage =
          scores.map((s) => s.socialScore).reduce((a, b) => a + b) /
          scores.length;
      final governanceAverage =
          scores.map((s) => s.governanceScore).reduce((a, b) => a + b) /
          scores.length;

      // Mettre à jour le document de benchmark
      await _firestore.collection('esg_benchmarks').doc('global').set({
        'overall': overallAverage,
        'environmental': environmentalAverage,
        'social': socialAverage,
        'governance': governanceAverage,
        'userCount': scores.length,
        'lastUpdated': Timestamp.now(),
        'calculationDate': DateTime.now().toIso8601String(),
      });

      AppLogger.info(
        'Benchmarks ESG globaux mis à jour avec ${scores.length} utilisateurs',
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la mise à jour des benchmarks globaux',
        e,
      );
    }
  }

  // Méthodes privées

  Map<String, ESGMonthlyData> _calculateMonthlyESGData(
    List<TransactionModel> transactions,
  ) {
    final Map<String, ESGMonthlyData> monthlyData = {};

    // Grouper les transactions par mois
    final Map<String, List<TransactionModel>> monthlyTransactions = {};
    for (final transaction in transactions) {
      final monthKey =
          '${transaction.date.toDate().year}-${transaction.date.toDate().month.toString().padLeft(2, '0')}';
      monthlyTransactions.putIfAbsent(monthKey, () => []).add(transaction);
    }

    // Calculer les données ESG pour chaque mois
    for (final entry in monthlyTransactions.entries) {
      final monthTransactions = entry.value;
      final categoryFootprints = _carbonService.getCategoryFootprints(
        monthTransactions,
      );
      final totalFootprint = categoryFootprints.values.fold<double>(
        0.0,
        (total, val) => total + val,
      );

      monthlyData[entry.key] = ESGMonthlyData(
        month: entry.key,
        totalFootprint: totalFootprint,
        categoryBreakdown: categoryFootprints,
        transactionCount: monthTransactions.length,
        averageFootprintPerTransaction:
            totalFootprint / max(1, monthTransactions.length),
      );
    }

    return monthlyData;
  }

  Map<String, double> _calculateCategoryTrends(
    List<TransactionModel> transactions,
  ) {
    final categoryTrends = <String, double>{};
    final categoryFootprints = _carbonService.getCategoryFootprints(
      transactions,
    );

    // Calculer la tendance par catégorie (simple pour l'instant)
    for (final entry in categoryFootprints.entries) {
      // Pour l'instant, on utilise une valeur basée sur l'impact total
      // Dans une version avancée, on pourrait calculer les tendances temporelles
      categoryTrends[entry.key] = entry.value;
    }

    return categoryTrends;
  }

  List<String> _identifyImprovements(Map<String, ESGMonthlyData> monthlyData) {
    final improvements = <String>[];
    final sortedMonths = monthlyData.keys.toList()..sort();

    if (sortedMonths.length >= 2) {
      final firstMonth = monthlyData[sortedMonths.first]!;
      final lastMonth = monthlyData[sortedMonths.last]!;

      if (lastMonth.totalFootprint < firstMonth.totalFootprint) {
        improvements.add(
          'Réduction de l\'empreinte carbone de ${((firstMonth.totalFootprint - lastMonth.totalFootprint) / firstMonth.totalFootprint * 100).toStringAsFixed(1)}%',
        );
      }

      if (lastMonth.averageFootprintPerTransaction <
          firstMonth.averageFootprintPerTransaction) {
        improvements.add('Meilleure efficacité par transaction');
      }
    }

    return improvements;
  }

  List<String> _identifyRegressions(Map<String, ESGMonthlyData> monthlyData) {
    final regressions = <String>[];
    final sortedMonths = monthlyData.keys.toList()..sort();

    if (sortedMonths.length >= 2) {
      final firstMonth = monthlyData[sortedMonths.first]!;
      final lastMonth = monthlyData[sortedMonths.last]!;

      if (lastMonth.totalFootprint > firstMonth.totalFootprint) {
        regressions.add(
          'Augmentation de l\'empreinte carbone de ${((lastMonth.totalFootprint - firstMonth.totalFootprint) / firstMonth.totalFootprint * 100).toStringAsFixed(1)}%',
        );
      }

      if (lastMonth.averageFootprintPerTransaction >
          firstMonth.averageFootprintPerTransaction) {
        regressions.add('Moins d\'efficacité par transaction');
      }
    }

    return regressions;
  }

  ESGLTrend _calculateOverallTrend(Map<String, ESGMonthlyData> monthlyData) {
    final sortedMonths = monthlyData.keys.toList()..sort();

    if (sortedMonths.length < 2) return ESGLTrend.stable;

    final firstMonth = monthlyData[sortedMonths.first]!;
    final lastMonth = monthlyData[sortedMonths.last]!;

    final difference = lastMonth.totalFootprint - firstMonth.totalFootprint;
    final threshold = firstMonth.totalFootprint * 0.1; // 10% de variation

    if (difference > threshold) return ESGLTrend.increasing;
    if (difference < -threshold) return ESGLTrend.decreasing;
    return ESGLTrend.stable;
  }

  Future<Map<String, double>> _calculatePercentiles(
    String userId,
    ESGScore userScore,
  ) async {
    // Simplification : calcul basé sur le score global
    // Dans une version réelle, il faudrait calculer les vrais percentiles

    final percentile = (userScore.overallScore / 100 * 100).clamp(0, 100);

    return {
      'overall': percentile.toDouble(),
      'environmental': (userScore.environmentalScore / 100 * 100)
          .clamp(0, 100)
          .toDouble(),
      'social': (userScore.socialScore / 100 * 100).clamp(0, 100).toDouble(),
      'governance': (userScore.governanceScore / 100 * 100)
          .clamp(0, 100)
          .toDouble(),
    };
  }

  List<String> _identifyStrengths(
    ESGScore userScore,
    Map<String, double> benchmarks,
  ) {
    final strengths = <String>[];

    if (userScore.environmentalScore > benchmarks['environmental']!) {
      strengths.add('Performance environnementale supérieure à la moyenne');
    }

    if (userScore.socialScore > benchmarks['social']!) {
      strengths.add('Impact social positif remarquable');
    }

    if (userScore.governanceScore > benchmarks['governance']!) {
      strengths.add('Excellente gouvernance financière');
    }

    if (userScore.overallScore > 75) {
      strengths.add('Score ESG global exceptionnel');
    }

    return strengths;
  }

  List<String> _identifyAreasForImprovement(
    ESGScore userScore,
    Map<String, double> benchmarks,
  ) {
    final areas = <String>[];

    if (userScore.environmentalScore < benchmarks['environmental']!) {
      areas.add('Impact environnemental à améliorer');
    }

    if (userScore.socialScore < benchmarks['social']!) {
      areas.add('Engagement social à renforcer');
    }

    if (userScore.governanceScore < benchmarks['governance']!) {
      areas.add('Gouvernance financière à optimiser');
    }

    if (userScore.overallScore < 50) {
      areas.add('Score ESG global nécessitant une attention particulière');
    }

    return areas;
  }

  int _comparePriority(RecommendationPriority a, RecommendationPriority b) {
    const priorityOrder = [
      RecommendationPriority.urgent,
      RecommendationPriority.high,
      RecommendationPriority.medium,
      RecommendationPriority.low,
    ];

    return priorityOrder.indexOf(a).compareTo(priorityOrder.indexOf(b));
  }

  Future<double> _calculateSustainableSpendingRatio(String userId) async {
    try {
      // Récupérer les transactions récentes
      final transactionsSnapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .where(
            'date',
            isGreaterThan: DateTime.now().subtract(const Duration(days: 30)),
          )
          .get();

      final transactions = transactionsSnapshot.docs
          .map((doc) => TransactionModel.fromJson(doc.data()))
          .where((t) => t.type == TransactionType.expense)
          .toList();

      if (transactions.isEmpty) return 0.0;

      final sustainableCategories = [
        'services_education',
        'services_sante',
        'alimentation_legumes',
      ];
      double sustainableAmount = 0;
      double totalAmount = 0;

      for (final transaction in transactions) {
        totalAmount += transaction.amount;
        final categoryKey = _carbonService.getCategoryKey(transaction.category);
        if (sustainableCategories.contains(categoryKey)) {
          sustainableAmount += transaction.amount;
        }
      }

      return totalAmount > 0 ? sustainableAmount / totalAmount : 0.0;
    } catch (e) {
      AppLogger.error('Erreur lors du calcul du ratio de dépenses durables', e);
      return 0.0;
    }
  }

  Future<double> _calculateLocalConsumptionRatio(String userId) async {
    try {
      // Logique similaire à _calculateSustainableSpendingRatio
      // pour les produits locaux
      return 0.15; // Valeur simulée pour l'instant
    } catch (e) {
      AppLogger.error(
        'Erreur lors du calcul du ratio de consommation locale',
        e,
      );
      return 0.0;
    }
  }
}

// Classes de données pour les analyses ESG

class ESGMonthlyData {
  final String month;
  final double totalFootprint;
  final Map<String, double> categoryBreakdown;
  final int transactionCount;
  final double averageFootprintPerTransaction;

  ESGMonthlyData({
    required this.month,
    required this.totalFootprint,
    required this.categoryBreakdown,
    required this.transactionCount,
    required this.averageFootprintPerTransaction,
  });
}

class ESGTrendAnalysis {
  final String userId;
  final DateTime startDate;
  final DateTime endDate;
  final Map<String, ESGMonthlyData> monthlyData;
  final Map<String, double> categoryTrends;
  final List<String> improvements;
  final List<String> regressions;
  final ESGLTrend overallTrend;

  ESGTrendAnalysis({
    required this.userId,
    required this.startDate,
    required this.endDate,
    required this.monthlyData,
    required this.categoryTrends,
    required this.improvements,
    required this.regressions,
    required this.overallTrend,
  });
}

enum ESGLTrend { increasing, decreasing, stable }

class ESGBenchmarkComparison {
  final String userId;
  final ESGScore userScore;
  final Map<String, double> benchmarkScores;
  final Map<String, double> percentiles;
  final List<String> strengths;
  final List<String> areasForImprovement;
  final DateTime lastUpdated;

  ESGBenchmarkComparison({
    required this.userId,
    required this.userScore,
    required this.benchmarkScores,
    required this.percentiles,
    required this.strengths,
    required this.areasForImprovement,
    required this.lastUpdated,
  });
}

class ESGRecommendation {
  final String id;
  final String title;
  final String description;
  final String category;
  final RecommendationPriority priority;
  final double potentialImpact; // amélioration potentielle du score
  final String difficulty;
  final String estimatedTime;
  final List<String> actionSteps;

  ESGRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.potentialImpact,
    required this.difficulty,
    required this.estimatedTime,
    required this.actionSteps,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'priority': priority.name,
      'potentialImpact': potentialImpact,
      'difficulty': difficulty,
      'estimatedTime': estimatedTime,
      'actionSteps': actionSteps,
    };
  }

  factory ESGRecommendation.fromFirestore(Map<String, dynamic> data) {
    return ESGRecommendation(
      id: data['id'],
      title: data['title'],
      description: data['description'],
      category: data['category'],
      priority: RecommendationPriority.values.byName(data['priority']),
      potentialImpact: (data['potentialImpact'] ?? 0).toDouble(),
      difficulty: data['difficulty'],
      estimatedTime: data['estimatedTime'],
      actionSteps: List<String>.from(data['actionSteps'] ?? []),
    );
  }
}

enum RecommendationPriority { urgent, high, medium, low }
