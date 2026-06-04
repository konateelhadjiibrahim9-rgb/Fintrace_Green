import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../models/carbon_footprint_model.dart';
import '../models/esg_score_model.dart';

/// Service de calcul et gestion de l'empreinte carbone
/// Fournit des analyses ESG personnalisées pour les transactions
class CarbonFootprintService {
  static final CarbonFootprintService _instance =
      CarbonFootprintService._internal();
  factory CarbonFootprintService() => _instance;
  CarbonFootprintService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Facteurs d'émission carbone par catégorie (kg CO2e/FCFA)
  static const Map<String, double> _emissionFactors = {
    // Transport
    'transport_essence': 0.000085, // 85g CO2/FCFA
    'transport_diesel': 0.000092, // 92g CO2/FCFA
    'transport_taxi': 0.000078, // 78g CO2/FCFA
    'transport_bus': 0.000045, // 45g CO2/FCFA
    'transport_avion': 0.000250, // 250g CO2/FCFA
    'transport_train': 0.000025, // 25g CO2/FCFA
    // Alimentation
    'alimentation_viande': 0.000150, // 150g CO2/FCFA
    'alimentation_poisson': 0.000080, // 80g CO2/FCFA
    'alimentation_laitier': 0.000060, // 60g CO2/FCFA
    'alimentation_legumes': 0.000020, // 20g CO2/FCFA
    'alimentation_fruits': 0.000025, // 25g CO2/FCFA
    'alimentation_cereales': 0.000030, // 30g CO2/FCFA
    'alimentation_boissons': 0.000040, // 40g CO2/FCFA
    'restaurant': 0.000110, // 110g CO2/FCFA
    // Shopping
    'shopping_vetements': 0.000120, // 120g CO2/FCFA
    'shopping_electronique': 0.000180, // 180g CO2/FCFA
    'shopping_meubles': 0.000160, // 160g CO2/FCFA
    'shopping_livre': 0.000050, // 50g CO2/FCFA
    'shopping_sport': 0.000090, // 90g CO2/FCFA
    'shopping_beauté': 0.000070, // 70g CO2/FCFA
    // Services
    'services_telecom': 0.000035, // 35g CO2/FCFA
    'services_streaming': 0.000025, // 25g CO2/FCFA
    'services_sante': 0.000045, // 45g CO2/FCFA
    'services_education': 0.000030, // 30g CO2/FCFA
    'services_loisir': 0.000055, // 55g CO2/FCFA
    // Énergie
    'energie_electricite': 0.000065, // 65g CO2/FCFA
    'energie_gaz': 0.000055, // 55g CO2/FCFA
    'energie_eau': 0.000015, // 15g CO2/FCFA
    // Logement
    'logement_loyer': 0.000040, // 40g CO2/FCFA
    'logement_entretien': 0.000060, // 60g CO2/FCFA
    // Par défaut
    'default': 0.000050, // 50g CO2/FCFA
  };

  // Catégories ESG par défaut
  static const Map<String, String> _esgCategories = {
    'transport_essence': 'transport',
    'transport_diesel': 'transport',
    'transport_taxi': 'transport',
    'transport_bus': 'transport',
    'transport_avion': 'transport',
    'transport_train': 'transport',
    'alimentation_viande': 'alimentation',
    'alimentation_poisson': 'alimentation',
    'alimentation_laitier': 'alimentation',
    'alimentation_legumes': 'alimentation',
    'alimentation_fruits': 'alimentation',
    'alimentation_cereales': 'alimentation',
    'alimentation_boissons': 'alimentation',
    'restaurant': 'alimentation',
    'shopping_vetements': 'shopping',
    'shopping_electronique': 'shopping',
    'shopping_meubles': 'shopping',
    'shopping_livre': 'shopping',
    'shopping_sport': 'shopping',
    'shopping_beauté': 'shopping',
    'services_telecom': 'services',
    'services_streaming': 'services',
    'services_sante': 'services',
    'services_education': 'services',
    'services_loisir': 'services',
    'energie_electricite': 'energie',
    'energie_gaz': 'energie',
    'energie_eau': 'energie',
    'logement_loyer': 'logement',
    'logement_entretien': 'logement',
  };

  /// Calculer l'empreinte carbone d'une transaction
  CarbonFootprint calculateTransactionFootprint(TransactionModel transaction) {
    if (transaction.type == TransactionType.income) {
      return CarbonFootprint(
        transactionId: transaction.id,
        amount: transaction.amount,
        category: transaction.category,
        carbonKg: 0, // Les revenus n'ont pas d'empreinte directe
        esgCategory: 'income',
        emissionFactor: 0,
        isHighImpact: false,
        alternatives: [],
        createdAt: DateTime.now(),
      );
    }

    final categoryKey = getCategoryKey(transaction.category);
    final emissionFactor =
        _emissionFactors[categoryKey] ?? _emissionFactors['default']!;
    final carbonKg = transaction.amount * emissionFactor;
    final esgCategory = _esgCategories[categoryKey] ?? 'other';

    return CarbonFootprint(
      transactionId: transaction.id,
      amount: transaction.amount,
      category: transaction.category,
      carbonKg: carbonKg,
      esgCategory: esgCategory,
      emissionFactor: emissionFactor,
      isHighImpact: carbonKg > 10.0, // > 10kg CO2 considéré comme haut impact
      alternatives: _getAlternatives(transaction.category, carbonKg),
      createdAt: DateTime.now(),
    );
  }

  /// Calculer l'empreinte carbone totale pour une liste de transactions
  Map<String, double> getCategoryFootprints(
    List<TransactionModel> transactions,
  ) {
    final Map<String, double> categoryFootprints = {};

    for (final transaction in transactions) {
      if (transaction.type == TransactionType.expense) {
        final footprint = calculateTransactionFootprint(transaction);
        final esgCategory = footprint.esgCategory;

        categoryFootprints[esgCategory] =
            (categoryFootprints[esgCategory] ?? 0) + footprint.carbonKg;
      }
    }

    return categoryFootprints;
  }

  /// Obtenir les tendances d'empreinte carbone sur une période
  CarbonTrend getFootprintTrend(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate,
  ) {
    final filteredTransactions = transactions
        .where(
          (t) =>
              t.date.toDate().isAfter(
                startDate.subtract(const Duration(days: 1)),
              ) &&
              t.date.toDate().isBefore(endDate.add(const Duration(days: 1))),
        )
        .toList();

    // Calculer l'empreinte par mois
    final Map<String, double> monthlyFootprints = {};

    for (final transaction in filteredTransactions) {
      if (transaction.type == TransactionType.expense) {
        final monthKey =
            '${transaction.date.toDate().year}-${transaction.date.toDate().month.toString().padLeft(2, '0')}';
        final footprint = calculateTransactionFootprint(transaction);

        monthlyFootprints[monthKey] =
            (monthlyFootprints[monthKey] ?? 0) + footprint.carbonKg;
      }
    }

    // Calculer la tendance
    final sortedMonths = monthlyFootprints.keys.toList()..sort();
    double trendPercentage = 0;

    if (sortedMonths.length >= 2) {
      final firstMonth = monthlyFootprints[sortedMonths.first] ?? 0;
      final lastMonth = monthlyFootprints[sortedMonths.last] ?? 0;

      if (firstMonth > 0) {
        trendPercentage = ((lastMonth - firstMonth) / firstMonth) * 100;
      }
    }

    return CarbonTrend(
      startDate: startDate,
      endDate: endDate,
      monthlyFootprints: monthlyFootprints,
      totalFootprint: monthlyFootprints.values.fold(
        0,
        (total, val) => total + val,
      ),
      trendPercentage: trendPercentage,
      transactionCount: filteredTransactions.length,
    );
  }

  /// Calculer le score ESG global d'un utilisateur
  Future<ESGScore> calculateESGScore(String userId) async {
    try {
      // Récupérer les transactions de l'utilisateur
      final transactionsSnapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true)
          .limit(1000) // Limiter pour performance
          .get();

      final transactions = transactionsSnapshot.docs
          .map((doc) => TransactionModel.fromJson(doc.data()))
          .toList();

      // Calculer l'empreinte par catégorie
      final categoryFootprints = getCategoryFootprints(transactions);
      final totalFootprint = categoryFootprints.values.fold(
        0.0,
        (total, val) => total + val,
      );

      // Calculer les scores individuels
      final environmentalScore = _calculateEnvironmentalScore(
        totalFootprint,
        transactions.length.toDouble(),
      );
      final socialScore = _calculateSocialScore(transactions);
      final governanceScore = _calculateGovernanceScore(userId, transactions);

      // Score ESG global (moyenne pondérée)
      final overallScore =
          (environmentalScore * 0.5) +
          (socialScore * 0.3) +
          (governanceScore * 0.2);

      return ESGScore(
        userId: userId,
        overallScore: overallScore,
        environmentalScore: environmentalScore,
        socialScore: socialScore,
        governanceScore: governanceScore,
        totalCarbonFootprint: totalFootprint.toDouble(),
        categoryBreakdown: categoryFootprints,
        lastCalculated: DateTime.now(),
        recommendations: _generateRecommendations(
          overallScore,
          categoryFootprints,
        ),
      );
    } catch (e) {
      AppLogger.error('Erreur lors du calcul du score ESG', e);
      return ESGScore(
        userId: userId,
        overallScore: 50, // Score neutre en cas d'erreur
        environmentalScore: 50,
        socialScore: 50,
        governanceScore: 50,
        totalCarbonFootprint: 0,
        categoryBreakdown: {},
        lastCalculated: DateTime.now(),
        recommendations: ['Erreur lors du calcul. Veuillez réessayer.'],
      );
    }
  }

  /// Sauvegarder l'empreinte carbone d'une transaction
  Future<void> saveTransactionFootprint(
    String userId,
    CarbonFootprint footprint,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('carbon_footprints')
          .doc(footprint.transactionId)
          .set(footprint.toFirestore());
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la sauvegarde de l\'empreinte carbone',
        e,
      );
    }
  }

  /// Obtenir les alternatives durables pour une catégorie
  List<SustainableAlternative> getSustainableAlternatives(String category) {
    return _getAlternatives(category, 0);
  }

  /// Générer des conseils ESG personnalisés
  List<String> generatePersonalizedAdvice(ESGScore esgScore) {
    final List<String> advice = [];

    // Conseils environnementaux
    if (esgScore.environmentalScore < 60) {
      advice.add(
        '🌱 Réduisez votre impact carbone en privilégiant les transports en commun',
      );
      advice.add(
        '🥗 Optez pour des repas plus végétariens pour diminuer votre empreinte',
      );
    }

    // Conseils sociaux
    if (esgScore.socialScore < 60) {
      advice.add('🤝 Soutenez les entreprises locales et éthiques');
      advice.add(
        '📚 Investissez dans votre éducation et celle de votre communauté',
      );
    }

    // Conseils de gouvernance
    if (esgScore.governanceScore < 60) {
      advice.add('📊 Suivez régulièrement votre budget et vos objectifs');
      advice.add('💡 Planifiez vos dépenses à long terme');
    }

    // Conseils basés sur les catégories les plus impactantes
    if (esgScore.categoryBreakdown.isNotEmpty) {
      final topCategory = esgScore.categoryBreakdown.entries.reduce(
        (a, b) => a.value > b.value ? a : b,
      );

      switch (topCategory.key) {
        case 'transport':
          advice.add(
            '🚴‍♂️ Essayez le vélo ou la marche pour les courts trajets',
          );
          break;
        case 'alimentation':
          advice.add('🛒 Achetez local et de saison pour réduire l\'empreinte');
          break;
        case 'shopping':
          advice.add('♻️ Privilégiez les produits d\'occasion ou recyclés');
          break;
      }
    }

    return advice;
  }

  // Méthodes privées

  /// Get category key for carbon footprint calculation
  String getCategoryKey(String category) {
    // Normaliser la catégorie et la mapper aux clés d'émission
    final normalized = category.toLowerCase().replaceAll(' ', '_');

    // Mappings spécifiques pour les catégories communes
    final mappings = {
      'carburant': 'transport_essence',
      'essence': 'transport_essence',
      'diesel': 'transport_diesel',
      'taxi': 'transport_taxi',
      'bus': 'transport_bus',
      'avion': 'transport_avion',
      'train': 'transport_train',
      'viande': 'alimentation_viande',
      'poisson': 'alimentation_poisson',
      'lait': 'alimentation_laitier',
      'légumes': 'alimentation_legumes',
      'fruits': 'alimentation_fruits',
      'céréales': 'alimentation_cereales',
      'boissons': 'alimentation_boissons',
      'vêtements': 'shopping_vetements',
      'électronique': 'shopping_electronique',
      'meubles': 'shopping_meubles',
      'livres': 'shopping_livre',
      'sport': 'shopping_sport',
      'beauté': 'shopping_beauté',
      'téléphone': 'services_telecom',
      'internet': 'services_telecom',
      'streaming': 'services_streaming',
      'santé': 'services_sante',
      'éducation': 'services_education',
      'loisir': 'services_loisir',
      'électricité': 'energie_electricite',
      'gaz': 'energie_gaz',
      'eau': 'energie_eau',
      'loyer': 'logement_loyer',
      'entretien': 'logement_entretien',
    };

    return mappings[normalized] ?? normalized;
  }

  List<SustainableAlternative> _getAlternatives(
    String category,
    double currentImpact,
  ) {
    final categoryKey = getCategoryKey(category);

    switch (categoryKey) {
      case 'transport_essence':
      case 'transport_diesel':
        return [
          SustainableAlternative(
            name: 'Transport en commun',
            description: 'Bus ou métro pour réduire l\'empreinte de 70%',
            carbonReduction: 0.7,
            costDifference: -0.5, // 50% moins cher
            difficulty: 'Facile',
          ),
          SustainableAlternative(
            name: 'Vélo ou marche',
            description: 'Zéro émission pour les courts trajets',
            carbonReduction: 1.0,
            costDifference: -1.0, // Gratuit
            difficulty: 'Modéré',
          ),
        ];

      case 'alimentation_viande':
        return [
          SustainableAlternative(
            name: 'Protéines végétales',
            description:
                'Légumineuses et tofu pour réduire l\'empreinte de 80%',
            carbonReduction: 0.8,
            costDifference: -0.3, // 30% moins cher
            difficulty: 'Facile',
          ),
          SustainableAlternative(
            name: 'Viande locale',
            description:
                'Privilégier les producteurs locaux pour réduire transport',
            carbonReduction: 0.2,
            costDifference: 0.1, // 10% plus cher
            difficulty: 'Facile',
          ),
        ];

      case 'shopping_vetements':
        return [
          SustainableAlternative(
            name: 'Vêtements d\'occasion',
            description: 'Seconde main pour réduire l\'empreinte de 90%',
            carbonReduction: 0.9,
            costDifference: -0.7, // 70% moins cher
            difficulty: 'Facile',
          ),
          SustainableAlternative(
            name: 'Marques éthiques',
            description: 'Marques durables et locales',
            carbonReduction: 0.4,
            costDifference: 0.2, // 20% plus cher
            difficulty: 'Facile',
          ),
        ];

      default:
        return [
          SustainableAlternative(
            name: 'Consommation locale',
            description: 'Privilégier les produits locaux',
            carbonReduction: 0.3,
            costDifference: 0.0,
            difficulty: 'Facile',
          ),
        ];
    }
  }

  double _calculateEnvironmentalScore(
    double totalFootprint,
    double transactionCount,
  ) {
    // Score basé sur l'empreinte carbone moyenne (environ 50kg CO2/mois pour un utilisateur moyen)
    final averageMonthlyFootprint = 50.0;
    final userMonthlyFootprint =
        totalFootprint / max(1, transactionCount / 30); // Estimation mensuelle

    // Score inversé : moins d'empreinte = meilleur score
    final ratio = averageMonthlyFootprint / max(1, userMonthlyFootprint);
    final score = (ratio * 100).clamp(0.0, 100.0);

    return score.toDouble();
  }

  double _calculateSocialScore(List<TransactionModel> transactions) {
    // Score basé sur la diversité des dépenses sociales et éducatives
    int socialTransactions = 0;

    for (final transaction in transactions) {
      if (transaction.type == TransactionType.expense) {
        final category = getCategoryKey(transaction.category);
        if (category.startsWith('services_') ||
            category.contains('education') ||
            category.contains('sante')) {
          socialTransactions++;
        }
      }
    }

    final socialRatio = socialTransactions / max(1, transactions.length);
    return (socialRatio * 100).clamp(0, 100).toDouble();
  }

  double _calculateGovernanceScore(
    String userId,
    List<TransactionModel> transactions,
  ) {
    // Score basé sur la régularité et la planification financière
    // Pour l'instant, basé sur la diversité des catégories (signe de bonne gestion)
    final Set<String> uniqueCategories = {};

    for (final transaction in transactions) {
      if (transaction.type == TransactionType.expense) {
        uniqueCategories.add(transaction.category);
      }
    }

    // Plus de diversité = meilleure gouvernance (jusqu'à un certain point)
    final diversityScore = (uniqueCategories.length / 10 * 100).clamp(0, 100);
    return diversityScore.toDouble();
  }

  List<String> _generateRecommendations(
    double overallScore,
    Map<String, double> categoryFootprints,
  ) {
    final List<String> recommendations = [];

    if (overallScore < 50) {
      recommendations.add(
        '🚨 Votre impact environnemental nécessite une attention immédiate',
      );
    } else if (overallScore < 70) {
      recommendations.add(
        '📈 Bonnes bases, mais des améliorations sont possibles',
      );
    } else {
      recommendations.add('🌟 Excellent ! Continuez vos efforts durables');
    }

    // Recommandations par catégorie
    if (categoryFootprints['transport'] != null &&
        categoryFootprints['transport']! > 20) {
      recommendations.add(
        '🚗 Votre impact transport est élevé. Considérez les alternatives',
      );
    }

    if (categoryFootprints['alimentation'] != null &&
        categoryFootprints['alimentation']! > 30) {
      recommendations.add(
        '🥩 Réduisez la consommation de viande pour diminuer votre impact',
      );
    }

    if (categoryFootprints['shopping'] != null &&
        categoryFootprints['shopping']! > 25) {
      recommendations.add('🛍️ Optez pour le shopping durable et local');
    }

    return recommendations;
  }
}
