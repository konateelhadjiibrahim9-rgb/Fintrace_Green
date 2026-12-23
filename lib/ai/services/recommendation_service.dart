import '../../core/utils/app_logger.dart';

double _readFiniteDouble(Object? value, String field) {
  if (value is! num || !value.toDouble().isFinite) {
    throw FormatException('$field doit être un nombre fini');
  }
  return value.toDouble();
}

/// Modèle de recommandation financière
class FinancialRecommendation {
  final String id;
  final String title;
  final String description;
  final String category;
  final double priority;
  final List<String> actionSteps;
  final double potentialSavings;
  final String difficulty; // 'easy', 'medium', 'hard'
  final DateTime createdAt;

  FinancialRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.actionSteps,
    required this.potentialSavings,
    required this.difficulty,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'priority': priority,
      'actionSteps': actionSteps,
      'potentialSavings': potentialSavings,
      'difficulty': difficulty,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FinancialRecommendation.fromJson(Map<String, dynamic> json) {
    return FinancialRecommendation(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      category: json['category'],
      priority: json['priority'].toDouble(),
      actionSteps: List<String>.from(json['actionSteps']),
      potentialSavings: json['potentialSavings'].toDouble(),
      difficulty: json['difficulty'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

/// Service de recommandations financières personnalisées
class RecommendationService {
  /// Génère des recommandations personnalisées basées sur le profil utilisateur
  Future<List<FinancialRecommendation>> generateRecommendations(
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> recentTransactions,
  ) async {
    try {
      AppLogger.info('💡 Génération de recommandations personnalisées...');

      final recommendations = <FinancialRecommendation>[];

      // Analyser le profil et les transactions
      final analysis = _analyzeFinancialProfile(
        userProfile,
        recentTransactions,
      );

      // Générer des recommandations basées sur l'analyse
      recommendations.addAll(_generateBudgetRecommendations(analysis));
      recommendations.addAll(_generateSavingsRecommendations(analysis));
      recommendations.addAll(_generateExpenseRecommendations(analysis));
      recommendations.addAll(_generateLifestyleRecommendations(analysis));

      // Trier par priorité
      recommendations.sort((a, b) => b.priority.compareTo(a.priority));

      // Limiter à 10 recommandations maximum
      return recommendations.take(10).toList();
    } catch (e) {
      AppLogger.error(
        '❌ Erreur génération recommandations',
        e,
        StackTrace.current,
      );
      return _getDefaultRecommendations();
    }
  }

  /// Analyse le profil financier de l'utilisateur
  Map<String, dynamic> _analyzeFinancialProfile(
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) {
    final analysis = <String, dynamic>{};

    // Calculer les statistiques de base
    if (transactions.isNotEmpty) {
      final amounts = transactions
          .map((t) => _readFiniteDouble(t['amount'], 'amount'))
          .toList();
      analysis['totalSpent'] = amounts.reduce((a, b) => a + b);
      analysis['avgTransaction'] = analysis['totalSpent'] / amounts.length;
      analysis['transactionCount'] = amounts.length;

      // Analyser par catégorie
      final categoryTotals = <String, double>{};
      for (final transaction in transactions) {
        final category = transaction['category'] as String? ?? 'other';
        final amount = _readFiniteDouble(transaction['amount'], 'amount');
        categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
      }
      analysis['categoryBreakdown'] = categoryTotals;

      // Identifier les catégories principales
      final sortedCategories = categoryTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      analysis['topCategory'] = sortedCategories.first.key;
      analysis['topCategoryAmount'] = sortedCategories.first.value;
    } else {
      analysis['totalSpent'] = 0.0;
      analysis['avgTransaction'] = 0.0;
      analysis['transactionCount'] = 0;
      analysis['categoryBreakdown'] = {};
    }

    // Ajouter les informations du profil
    analysis['monthlyIncome'] = _readFiniteDouble(
      userProfile['monthlyIncome'] ?? 0.0,
      'monthlyIncome',
    );
    analysis['savingsGoal'] = _readFiniteDouble(
      userProfile['savingsGoal'] ?? 0.0,
      'savingsGoal',
    );
    analysis['age'] = userProfile['age'] ?? 30;
    analysis['familySize'] = userProfile['familySize'] ?? 1;

    // Calculer les ratios
    final monthlyIncome = analysis['monthlyIncome'] as double;
    final totalSpent = analysis['totalSpent'] as double;
    if (monthlyIncome > 0) {
      analysis['savingsRate'] =
          ((monthlyIncome - totalSpent) / monthlyIncome) * 100;
      analysis['expenseRate'] = (totalSpent / monthlyIncome) * 100;
    } else {
      analysis['savingsRate'] = 0.0;
      analysis['expenseRate'] = 0.0;
    }

    return analysis;
  }

  /// Génère des recommandations budgétaires
  List<FinancialRecommendation> _generateBudgetRecommendations(
    Map<String, dynamic> analysis,
  ) {
    final recommendations = <FinancialRecommendation>[];
    final expenseRate = analysis['expenseRate'] as double;
    final monthlyIncome = analysis['monthlyIncome'] as double;

    // Si les dépenses dépassent 80% du revenu
    if (expenseRate > 80) {
      recommendations.add(
        FinancialRecommendation(
          id: 'budget_001',
          title: '🚨 Alertes Budget Élevé',
          description:
              'Vos dépenses représentent ${expenseRate.toStringAsFixed(1)}% de vos revenus. Il est temps de revoir votre budget.',
          category: 'budgeting',
          priority: 9.0,
          actionSteps: [
            'Analysez vos dépenses par catégorie',
            'Identifiez les dépenses non essentielles',
            'Fixez une limite de dépenses mensuelle',
            'Suivez vos dépenses quotidiennement',
          ],
          potentialSavings: (monthlyIncome * 0.2),
          difficulty: 'medium',
          createdAt: DateTime.now(),
        ),
      );
    }

    // Si le taux d'épargne est faible
    final savingsRate = analysis['savingsRate'] as double;
    if (savingsRate < 10) {
      recommendations.add(
        FinancialRecommendation(
          id: 'budget_002',
          title: '💰 Améliorez votre Taux d\'Épargne',
          description:
              'Votre taux d\'épargne actuel est de ${savingsRate.toStringAsFixed(1)}%. Visez au moins 10-20%.',
          category: 'savings',
          priority: 8.0,
          actionSteps: [
            'Automatisez vos épargnes chaque mois',
            'Commencez petit (5% du revenu)',
            'Augmentez progressivement votre taux d\'épargne',
            'Créez un compte épargne séparé',
          ],
          potentialSavings: (monthlyIncome * 0.1),
          difficulty: 'easy',
          createdAt: DateTime.now(),
        ),
      );
    }

    // Recommandation de budget 50/30/20
    if (expenseRate > 70) {
      recommendations.add(
        FinancialRecommendation(
          id: 'budget_003',
          title: '📊 Adoptez la Règle 50/30/20',
          description:
              '50% pour les besoins essentiels, 30% pour les loisirs, 20% pour l\'épargne.',
          category: 'budgeting',
          priority: 7.5,
          actionSteps: [
            'Calculez vos besoins essentiels (logement, nourriture, transport)',
            'Allouez 30% pour les loisirs et sorties',
            'Forcez-vous à épargner 20% avant tout',
            'Ajustez selon votre situation personnelle',
          ],
          potentialSavings: (monthlyIncome * 0.1),
          difficulty: 'medium',
          createdAt: DateTime.now(),
        ),
      );
    }

    return recommendations;
  }

  /// Génère des recommandations d'épargne
  List<FinancialRecommendation> _generateSavingsRecommendations(
    Map<String, dynamic> analysis,
  ) {
    final recommendations = <FinancialRecommendation>[];
    final monthlyIncome = analysis['monthlyIncome'] as double;
    final savingsGoal = analysis['savingsGoal'] as double;

    // Si pas d'objectif d'épargne défini
    if (savingsGoal == 0) {
      recommendations.add(
        FinancialRecommendation(
          id: 'savings_001',
          title: '🎯 Fixez-vous un Objectif d\'Épargne',
          description:
              'Avoir un objectif clair vous motivera à épargner plus régulièrement.',
          category: 'savings',
          priority: 8.5,
          actionSteps: [
            'Déterminez pourquoi vous épargnez (urgence, projet, retraite)',
            'Fixez un montant mensuel réaliste',
            'Calculez combien de temps pour atteindre votre objectif',
            'Célébrez chaque étape atteinte',
          ],
          potentialSavings: (monthlyIncome * 0.15),
          difficulty: 'easy',
          createdAt: DateTime.now(),
        ),
      );
    }

    // Recommandation fonds d'urgence
    recommendations.add(
      FinancialRecommendation(
        id: 'savings_002',
        title: '🛡️ Créez un Fonds d\'Urgence',
        description:
            'Visez 3-6 mois de dépenses essentielles pour faire face aux imprévus.',
        category: 'emergency',
        priority: 9.5,
        actionSteps: [
          'Calculez vos dépenses mensuelles essentielles',
          'Visez 3 fois ce montant comme objectif initial',
          'Épargnez automatiquement chaque mois',
          'Placez cet argent dans un compte séparé',
        ],
        potentialSavings: (monthlyIncome * 0.1),
        difficulty: 'medium',
        createdAt: DateTime.now(),
      ),
    );

    // Épargne pour la retraite (si âge approprié)
    final age = analysis['age'] as int;
    if (age >= 25 && age <= 45) {
      recommendations.add(
        FinancialRecommendation(
          id: 'savings_003',
          title: '🌅 Commencez à Épargner pour la Retraite',
          description:
              'Plus tôt vous commencez, plus la magie des intérêts composés travaille pour vous.',
          category: 'investments',
          priority: 7.0,
          actionSteps: [
            'Ouvrez un plan d\'épargne retraite',
            'Commencez avec 5% de votre salaire',
            'Augmentez chaque année avec vos augmentations',
            'Diversifiez vos investissements',
          ],
          potentialSavings: (monthlyIncome * 0.05),
          difficulty: 'hard',
          createdAt: DateTime.now(),
        ),
      );
    }

    return recommendations;
  }

  /// Génère des recommandations sur les dépenses
  List<FinancialRecommendation> _generateExpenseRecommendations(
    Map<String, dynamic> analysis,
  ) {
    final recommendations = <FinancialRecommendation>[];
    final categoryBreakdown =
        analysis['categoryBreakdown'] as Map<String, double>;
    final totalSpent = analysis['totalSpent'] as double;

    // Analyser la catégorie principale
    final topCategory = analysis['topCategory'] as String;
    final topCategoryAmount = analysis['topCategoryAmount'] as double;
    final topCategoryPercentage = (topCategoryAmount / totalSpent) * 100;

    // Si une catégorie domine les dépenses (>30%)
    if (topCategoryPercentage > 30) {
      recommendations.add(
        FinancialRecommendation(
          id: 'expense_001',
          title: '📉 Optimisez vos Dépenses $topCategory',
          description:
              'Vos dépenses $topCategory représentent ${topCategoryPercentage.toStringAsFixed(1)}% du total.',
          category: 'expenses',
          priority: 8.0,
          actionSteps: _getCategoryOptimizationSteps(topCategory),
          potentialSavings: (topCategoryAmount * 0.2),
          difficulty: 'medium',
          createdAt: DateTime.now(),
        ),
      );
    }

    // Recommandations spécifiques par catégorie
    if (categoryBreakdown.containsKey('food') &&
        categoryBreakdown['food']! > 50000) {
      recommendations.add(
        FinancialRecommendation(
          id: 'expense_002',
          title: '🍽️ Optimisez vos Dépenses Alimentaires',
          description:
              'Vos dépenses nourriture sont élevées. Voici comment les réduire.',
          category: 'expenses',
          priority: 7.5,
          actionSteps: [
            'Planifiez vos repas à la semaine',
            'Faites une liste de courses et respectez-la',
            'Cuisinez maison plus souvent',
            'Comparez les prix entre supermarchés',
          ],
          potentialSavings: 15000.0,
          difficulty: 'easy',
          createdAt: DateTime.now(),
        ),
      );
    }

    if (categoryBreakdown.containsKey('transport') &&
        categoryBreakdown['transport']! > 30000) {
      recommendations.add(
        FinancialRecommendation(
          id: 'expense_003',
          title: '🚗 Réduisez vos Coûts de Transport',
          description:
              'Le transport représente une part importante de vos dépenses.',
          category: 'expenses',
          priority: 7.0,
          actionSteps: [
            'Explorez le covoiturage',
            'Utilisez les transports en commun',
            'Regroupez vos déplacements',
            'Entretenez régulièrement votre véhicule',
          ],
          potentialSavings: 10000.0,
          difficulty: 'medium',
          createdAt: DateTime.now(),
        ),
      );
    }

    return recommendations;
  }

  /// Génère des recommandations de mode de vie
  List<FinancialRecommendation> _generateLifestyleRecommendations(
    Map<String, dynamic> analysis,
  ) {
    final recommendations = <FinancialRecommendation>[];
    final familySize = analysis['familySize'] as int;
    final monthlyIncome = analysis['monthlyIncome'] as double;

    // Recommandations selon la taille de la famille
    if (familySize > 1) {
      recommendations.add(
        FinancialRecommendation(
          id: 'lifestyle_001',
          title: '👪 Optimisez le Budget Familial',
          description:
              'Avec $familySize personne(s) dans la famille, une bonne organisation est clé.',
          category: 'lifestyle',
          priority: 7.5,
          actionSteps: [
            'Créez un budget familial commun',
            'Impliquez tout le monde dans les décisions',
            'Expliquez les finances aux enfants',
            'Planifiez les activités familiales économiques',
          ],
          potentialSavings: (monthlyIncome * 0.08),
          difficulty: 'medium',
          createdAt: DateTime.now(),
        ),
      );
    }

    // Recommandation revenus supplémentaires
    recommendations.add(
      FinancialRecommendation(
        id: 'lifestyle_002',
        title: '💹 Diversifiez vos Sources de Revenus',
        description:
            'Ne dépendez pas d\'une seule source de revenus pour plus de sécurité.',
        category: 'income',
        priority: 6.5,
        actionSteps: [
          'Identifiez vos compétences et passions',
          'Explorez le freelance ou consulting',
          'Envisagez un petit business parallèle',
          'Investissez dans votre formation',
        ],
        potentialSavings: (monthlyIncome * 0.2),
        difficulty: 'hard',
        createdAt: DateTime.now(),
      ),
    );

    // Recommandation bien-être financier
    recommendations.add(
      FinancialRecommendation(
        id: 'lifestyle_003',
        title: '🧘 Prenez Soin de votre Santé Financière',
        description: 'Le stress financier affecte votre bien-être général.',
        category: 'lifestyle',
        priority: 6.0,
        actionSteps: [
          'Revoyez vos finances chaque semaine',
          'Célébrez vos petites victoires',
          'Ne vous comparez pas aux autres',
          'Demandez de l\'aide si nécessaire',
        ],
        potentialSavings: 0.0,
        difficulty: 'easy',
        createdAt: DateTime.now(),
      ),
    );

    return recommendations;
  }

  /// Obtient les étapes d'optimisation selon la catégorie
  List<String> _getCategoryOptimizationSteps(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return [
          'Planifiez vos repas',
          'Achetez en vrac',
          'Réduisez le gaspillage alimentaire',
          'Comparez les prix',
        ];
      case 'transport':
        return [
          'Utilisez les transports en commun',
          'Covoiturez quand possible',
          'Entretenez votre véhicule',
          'Regroupez vos déplacements',
        ];
      case 'shopping':
        return [
          'Faites une liste avant d\'acheter',
          'Attendez 24h avant les gros achats',
          'Comparez les prix en ligne',
          'Achetez d\'occasion quand possible',
        ];
      case 'telecom':
        return [
          'Revoyez votre forfait mobile',
          'Négociez avec votre opérateur',
          'Utilisez le Wi-Fi autant que possible',
          'Optimisez vos abonnements',
        ];
      case 'entertainment':
        return [
          'Fixez un budget loisirs',
          'Explorez les activités gratuites',
          'Partagez les abonnements streaming',
          'Planifiez vos sorties',
        ];
      default:
        return [
          'Analysez vos habitudes',
          'Fixez des limites mensuelles',
          'Cherchez des alternatives moins chères',
          'Suivez vos dépenses régulièrement',
        ];
    }
  }

  /// Recommandations par défaut
  List<FinancialRecommendation> _getDefaultRecommendations() {
    return [
      FinancialRecommendation(
        id: 'default_001',
        title: '📊 Commencez à Suivre vos Dépenses',
        description:
            'Le suivi régulier est la première étape vers une meilleure santé financière.',
        category: 'budgeting',
        priority: 8.0,
        actionSteps: [
          'Enregistrez toutes vos dépenses',
          'Revoyez vos finances chaque semaine',
          'Identifiez vos habitudes de dépenses',
          'Fixez-vous un premier objectif simple',
        ],
        potentialSavings: 5000.0,
        difficulty: 'easy',
        createdAt: DateTime.now(),
      ),
      FinancialRecommendation(
        id: 'default_002',
        title: '💰 Créez un Fonds d\'Urgence',
        description:
            'Commencez petit avec 1000F, puis augmentez progressivement.',
        category: 'emergency',
        priority: 9.0,
        actionSteps: [
          'Ouvrez un compte séparé',
          'Automatisez un virement mensuel',
          'Visez 3 mois de dépenses essentielles',
          'N\'utilisez cet argent qu\'en cas d\'urgence réelle',
        ],
        potentialSavings: 10000.0,
        difficulty: 'medium',
        createdAt: DateTime.now(),
      ),
    ];
  }

  /// Met à jour une recommandation (marquer comme vue, appliquée, etc.)
  Future<void> updateRecommendationStatus(
    String userId,
    String recommendationId,
    String status,
  ) async {
    try {
      AppLogger.info(
        '📝 Mise à jour recommandation $recommendationId: $status',
      );

      // Implémenter la sauvegarde dans Firestore
      // Pour l'instant, juste logger l'action
    } catch (e) {
      AppLogger.error(
        '❌ Erreur mise à jour recommandation',
        e,
        StackTrace.current,
      );
    }
  }

  /// Calcule le potentiel d'épargne total
  double calculateTotalSavingsPotential(
    List<FinancialRecommendation> recommendations,
  ) {
    return recommendations.fold(0.0, (sum, rec) => sum + rec.potentialSavings);
  }

  /// Filtre les recommandations par difficulté
  List<FinancialRecommendation> filterByDifficulty(
    List<FinancialRecommendation> recommendations,
    String difficulty,
  ) {
    return recommendations
        .where((rec) => rec.difficulty == difficulty)
        .toList();
  }

  /// Filtre les recommandations par catégorie
  List<FinancialRecommendation> filterByCategory(
    List<FinancialRecommendation> recommendations,
    String category,
  ) {
    return recommendations.where((rec) => rec.category == category).toList();
  }
}
