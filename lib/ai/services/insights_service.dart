import '../../core/utils/app_logger.dart';

double _readFiniteDouble(Object? value, String field) {
  if (value is! num || !value.toDouble().isFinite) {
    throw FormatException('$field doit être un nombre fini');
  }
  return value.toDouble();
}

/// Modèle d'insight financier
class FinancialInsight {
  final String id;
  final String title;
  final String description;
  final String type; // 'warning', 'success', 'info', 'trend', 'opportunity'
  final double score; // 0-100
  final List<String> actionableSteps;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final String? category;

  FinancialInsight({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.score,
    required this.actionableSteps,
    required this.data,
    required this.createdAt,
    this.category,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type,
      'score': score,
      'actionableSteps': actionableSteps,
      'data': data,
      'createdAt': createdAt.toIso8601String(),
      'category': category,
    };
  }

  factory FinancialInsight.fromJson(Map<String, dynamic> json) {
    return FinancialInsight(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      type: json['type'],
      score: json['score'].toDouble(),
      actionableSteps: List<String>.from(json['actionableSteps']),
      data: json['data'],
      createdAt: DateTime.parse(json['createdAt']),
      category: json['category'],
    );
  }
}

/// Service d'insights financiers personnalisés
class InsightsService {
  /// Génère des insights financiers complets
  Future<List<FinancialInsight>> generateInsights(
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> recentTransactions,
    Map<String, dynamic> predictions,
  ) async {
    try {
      AppLogger.info('🧠 Génération des insights financiers personnalisés...');

      final insights = <FinancialInsight>[];

      // Analyser les données utilisateur
      final analysis = _performFinancialAnalysis(
        userProfile,
        recentTransactions,
      );

      // Générer les différents types d'insights
      insights.addAll(_generateSpendingInsights(analysis));
      insights.addAll(_generateSavingsInsights(analysis));
      insights.addAll(_generateTrendInsights(analysis, predictions));
      insights.addAll(_generateOpportunityInsights(analysis));
      insights.addAll(_generateWarningInsights(analysis));
      insights.addAll(_generateSuccessInsights(analysis));

      // Trier par score (pertinence)
      insights.sort((a, b) => b.score.compareTo(a.score));

      AppLogger.info('✅ ${insights.length} insights générés');
      return insights
          .take(15)
          .toList(); // Limiter à 15 insights les plus pertinents
    } catch (e) {
      AppLogger.error('❌ Erreur génération insights', e, StackTrace.current);
      return _getDefaultInsights();
    }
  }

  /// Effectue l'analyse financière complète
  Map<String, dynamic> _performFinancialAnalysis(
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) {
    final analysis = <String, dynamic>{};

    // Statistiques de base
    if (transactions.isNotEmpty) {
      final amounts = transactions
          .map((t) => _readFiniteDouble(t['amount'], 'amount'))
          .toList();
      analysis['totalSpent'] = amounts.reduce((a, b) => a + b);
      analysis['avgTransaction'] =
          amounts.reduce((a, b) => a + b) / amounts.length;
      analysis['transactionCount'] = amounts.length;
      analysis['maxTransaction'] = amounts.reduce((a, b) => a > b ? a : b);
      analysis['minTransaction'] = amounts.reduce((a, b) => a < b ? a : b);

      // Analyse par catégorie
      final categoryTotals = <String, double>{};
      final categoryCounts = <String, int>{};

      for (final transaction in transactions) {
        final category = transaction['category'] as String? ?? 'other';
        final amount = _readFiniteDouble(transaction['amount'], 'amount');
        categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
        categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
      }

      analysis['categoryBreakdown'] = categoryTotals;
      analysis['categoryFrequency'] = categoryCounts;

      // Catégorie principale
      final sortedCategories = categoryTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      analysis['topCategory'] = sortedCategories.first.key;
      analysis['topCategoryAmount'] = sortedCategories.first.value;
      analysis['topCategoryPercentage'] =
          (sortedCategories.first.value / analysis['totalSpent']) * 100;

      // Analyse temporelle
      final dailySpending = _analyzeDailySpending(transactions);
      analysis['dailySpending'] = dailySpending;
      analysis['avgDailySpending'] =
          dailySpending.values.reduce((a, b) => a + b) / dailySpending.length;

      // Jours de forte dépense
      final highSpendingDays = dailySpending.entries
          .where((e) => e.value > analysis['avgDailySpending'] * 1.5)
          .map((e) => e.key)
          .toList();
      analysis['highSpendingDays'] = highSpendingDays;

      // Analyse des habitudes
      analysis['weekendSpending'] = _calculateWeekendSpending(transactions);
      analysis['weekdaySpending'] = _calculateWeekdaySpending(transactions);
    } else {
      analysis['totalSpent'] = 0.0;
      analysis['avgTransaction'] = 0.0;
      analysis['transactionCount'] = 0;
      analysis['categoryBreakdown'] = {};
      analysis['topCategory'] = 'none';
      analysis['topCategoryPercentage'] = 0.0;
    }

    // Informations du profil
    analysis['monthlyIncome'] = _readFiniteDouble(
      userProfile['monthlyIncome'] ?? 0.0,
      'monthlyIncome',
    );
    analysis['age'] = userProfile['age'] ?? 30;
    analysis['familySize'] = userProfile['familySize'] ?? 1;
    analysis['financialGoals'] = userProfile['financialGoals'] ?? [];

    // Calculer les ratios financiers
    final monthlyIncome = analysis['monthlyIncome'] as double;
    final totalSpent = analysis['totalSpent'] as double;

    if (monthlyIncome > 0) {
      analysis['savingsRate'] =
          ((monthlyIncome - totalSpent) / monthlyIncome) * 100;
      analysis['expenseRate'] = (totalSpent / monthlyIncome) * 100;
      analysis['disposableIncome'] = monthlyIncome - totalSpent;
    } else {
      analysis['savingsRate'] = 0.0;
      analysis['expenseRate'] = 0.0;
      analysis['disposableIncome'] = 0.0;
    }

    // Score de santé financière
    analysis['financialHealthScore'] = _calculateFinancialHealthScore(analysis);

    return analysis;
  }

  /// Génère des insights sur les dépenses
  List<FinancialInsight> _generateSpendingInsights(
    Map<String, dynamic> analysis,
  ) {
    final insights = <FinancialInsight>[];

    // Insight sur la catégorie principale
    final topCategory = analysis['topCategory'] as String;
    final topCategoryPercentage = analysis['topCategoryPercentage'] as double;

    if (topCategoryPercentage > 40) {
      insights.add(
        FinancialInsight(
          id: 'spending_001',
          title: '🎯 Concentration des dépenses',
          description:
              'Vos dépenses $topCategory représentent ${topCategoryPercentage.toStringAsFixed(1)}% du total.',
          type: 'warning',
          score: 85.0,
          actionableSteps: [
            'Analysez pourquoi cette catégorie est si élevée',
            'Cherchez des alternatives moins coûteuses',
            'Fixez une limite mensuelle pour cette catégorie',
            'Suivez vos dépenses dans cette catégorie chaque semaine',
          ],
          data: {
            'category': topCategory,
            'percentage': topCategoryPercentage,
            'amount': analysis['topCategoryAmount'],
          },
          createdAt: DateTime.now(),
          category: 'spending',
        ),
      );
    }

    // Insight sur les transactions de grande valeur
    final maxTransaction = analysis['maxTransaction'] as double;
    final avgTransaction = analysis['avgTransaction'] as double;

    if (maxTransaction > avgTransaction * 3) {
      insights.add(
        FinancialInsight(
          id: 'spending_002',
          title: '💸 Transaction inhabituelle',
          description:
              'Vous avez effectué une transaction de ${maxTransaction.round()}F, bien au-dessus de votre moyenne.',
          type: 'warning',
          score: 75.0,
          actionableSteps: [
            'Vérifiez si cette transaction était nécessaire',
            'Planifiez mieux les grosses dépenses',
            'Envisagez des paiements étalés pour les gros achats',
            'Revoyez votre budget après les grosses dépenses',
          ],
          data: {
            'maxTransaction': maxTransaction,
            'avgTransaction': avgTransaction,
            'ratio': maxTransaction / avgTransaction,
          },
          createdAt: DateTime.now(),
          category: 'spending',
        ),
      );
    }

    // Insight sur les habitudes de week-end
    final weekendSpending = analysis['weekendSpending'] as double;
    final weekdaySpending = analysis['weekdaySpending'] as double;

    if (weekendSpending > weekdaySpending * 1.5) {
      insights.add(
        FinancialInsight(
          id: 'spending_003',
          title: '🎉 Dépenses de week-end élevées',
          description:
              'Vos dépenses de week-end sont ${(weekendSpending / weekdaySpending).toStringAsFixed(1)}x plus élevées que celles de la semaine.',
          type: 'info',
          score: 70.0,
          actionableSteps: [
            'Planifiez vos sorties de week-end à l\'avance',
            'Fixez un budget week-end spécifique',
            'Explorez des activités gratuites ou moins chères',
            'Limitez les dépenses impulsives le week-end',
          ],
          data: {
            'weekendSpending': weekendSpending,
            'weekdaySpending': weekdaySpending,
            'ratio': weekendSpending / weekdaySpending,
          },
          createdAt: DateTime.now(),
          category: 'spending',
        ),
      );
    }

    return insights;
  }

  /// Génère des insights sur l'épargne
  List<FinancialInsight> _generateSavingsInsights(
    Map<String, dynamic> analysis,
  ) {
    final insights = <FinancialInsight>[];

    final savingsRate = analysis['savingsRate'] as double;
    final disposableIncome = analysis['disposableIncome'] as double;

    // Insight sur le taux d'épargne
    if (savingsRate < 10) {
      insights.add(
        FinancialInsight(
          id: 'savings_001',
          title: '💰 Taux d\'épargne faible',
          description:
              'Votre taux d\'épargne actuel est de ${savingsRate.toStringAsFixed(1)}%, en dessous des 10% recommandés.',
          type: 'warning',
          score: 90.0,
          actionableSteps: [
            'Automatisez vos épargnes chaque mois',
            'Commencez petit avec 5% de vos revenus',
            'Augmentez progressivement votre taux d\'épargne',
            'Créez un objectif d\'épargne motivant',
          ],
          data: {
            'savingsRate': savingsRate,
            'recommendedRate': 10.0,
            'potentialSavings': (analysis['monthlyIncome'] as double) * 0.1,
          },
          createdAt: DateTime.now(),
          category: 'savings',
        ),
      );
    } else if (savingsRate > 30) {
      insights.add(
        FinancialInsight(
          id: 'savings_002',
          title: '🌟 Excellent taux d\'épargne',
          description:
              'Félicitations ! Votre taux d\'épargne de ${savingsRate.toStringAsFixed(1)}% est excellent.',
          type: 'success',
          score: 85.0,
          actionableSteps: [
            'Continuez vos bonnes habitudes',
            'Explorez des investissements pour faire fructifier votre épargne',
            'Diversifiez vos placements',
            'Considérez l\'investissement à long terme',
          ],
          data: {
            'savingsRate': savingsRate,
            'avgRate': 15.0,
            'status': 'excellent',
          },
          createdAt: DateTime.now(),
          category: 'savings',
        ),
      );
    }

    // Insight sur le revenu disponible
    if (disposableIncome > 0 && disposableIncome < 20000) {
      insights.add(
        FinancialInsight(
          id: 'savings_003',
          title: '🔍 Marge de manœuvre limitée',
          description:
              'Votre revenu disponible après dépenses est de ${disposableIncome.round()}F, ce qui limite votre flexibilité financière.',
          type: 'warning',
          score: 80.0,
          actionableSteps: [
            'Identifiez les dépenses à réduire',
            'Augmentez vos revenus si possible',
            'Priorisez les dépenses essentielles',
            'Créez un fonds d\'urgence en priorité',
          ],
          data: {
            'disposableIncome': disposableIncome,
            'recommendedMin': 50000.0,
            'gap': 50000.0 - disposableIncome,
          },
          createdAt: DateTime.now(),
          category: 'savings',
        ),
      );
    }

    return insights;
  }

  /// Génère des insights sur les tendances
  List<FinancialInsight> _generateTrendInsights(
    Map<String, dynamic> analysis,
    Map<String, dynamic> predictions,
  ) {
    final insights = <FinancialInsight>[];

    // Insight sur les prédictions de dépenses
    if (predictions.containsKey('spending')) {
      final spendingPredictions = predictions['spending'] as List;
      if (spendingPredictions.isNotEmpty) {
        final nextMonthPrediction = spendingPredictions.first;
        final predictedAmount = _readFiniteDouble(
          nextMonthPrediction['predictedAmount'],
          'predictedAmount',
        );
        final currentSpending = analysis['totalSpent'] as double;

        if (predictedAmount > currentSpending * 1.1) {
          insights.add(
            FinancialInsight(
              id: 'trend_001',
              title: '📈 Tendance à la hausse',
              description:
                  'Vos dépenses devraient augmenter de ${((predictedAmount / currentSpending - 1) * 100).toStringAsFixed(1)}% le mois prochain.',
              type: 'warning',
              score: 75.0,
              actionableSteps: [
                'Anticipez cette augmentation dans votre budget',
                'Identifiez les causes de cette hausse',
                'Prenez des mesures préventives maintenant',
                'Surveillance accrue de vos dépenses',
              ],
              data: {
                'currentSpending': currentSpending,
                'predictedSpending': predictedAmount,
                'increase': predictedAmount - currentSpending,
                'increasePercentage':
                    (predictedAmount / currentSpending - 1) * 100,
              },
              createdAt: DateTime.now(),
              category: 'trend',
            ),
          );
        } else if (predictedAmount < currentSpending * 0.9) {
          insights.add(
            FinancialInsight(
              id: 'trend_002',
              title: '📉 Tendance à la baisse',
              description:
                  'Vos dépenses devraient diminuer de ${((1 - predictedAmount / currentSpending) * 100).toStringAsFixed(1)}% le mois prochain.',
              type: 'success',
              score: 70.0,
              actionableSteps: [
                'Maintenez cette tendance positive',
                'Utilisez l\'économie pour augmenter votre épargne',
                'Récompensez-vous pour vos efforts',
                'Analysez ce qui a fonctionné',
              ],
              data: {
                'currentSpending': currentSpending,
                'predictedSpending': predictedAmount,
                'decrease': currentSpending - predictedAmount,
                'decreasePercentage':
                    (1 - predictedAmount / currentSpending) * 100,
              },
              createdAt: DateTime.now(),
              category: 'trend',
            ),
          );
        }
      }
    }

    return insights;
  }

  /// Génère des insights sur les opportunités
  List<FinancialInsight> _generateOpportunityInsights(
    Map<String, dynamic> analysis,
  ) {
    final insights = <FinancialInsight>[];

    final age = analysis['age'] as int;
    final monthlyIncome = analysis['monthlyIncome'] as double;

    // Opportunité d'investissement selon l'âge
    if (age >= 25 && age <= 35) {
      insights.add(
        FinancialInsight(
          id: 'opportunity_001',
          title: '🌅 Opportunité d\'investissement',
          description:
              'À $age ans, c\'est le moment idéal pour commencer à investir et bénéficier des intérêts composés.',
          type: 'opportunity',
          score: 80.0,
          actionableSteps: [
            'Ouvrez un compte-titres',
            'Commencez avec des ETF diversifiés',
            'Visez un investissement mensuel régulier',
            'Informez-vous sur les différents types d\'investissements',
          ],
          data: {
            'age': age,
            'recommendedStart': monthlyIncome * 0.1,
            'timeHorizon': 65 - age,
            'compoundInterestPotential': 'high',
          },
          createdAt: DateTime.now(),
          category: 'opportunity',
        ),
      );
    }

    // Opportunité d'augmentation de revenus
    if (monthlyIncome < 100000) {
      insights.add(
        FinancialInsight(
          id: 'opportunity_002',
          title: '💹 Potentiel d\'augmentation de revenus',
          description:
              'Votre revenu actuel peut être augmenté grâce à vos compétences et l\'économie locale.',
          type: 'opportunity',
          score: 75.0,
          actionableSteps: [
            'Identifiez vos compétences valorisables',
            'Explorez le freelance ou consulting',
            'Formez-vous pour des compétences en demande',
            'Créez une source de revenus complémentaire',
          ],
          data: {
            'currentIncome': monthlyIncome,
            'targetIncome': monthlyIncome * 1.3,
            'potentialIncrease': monthlyIncome * 0.3,
            'localMarket': 'growing',
          },
          createdAt: DateTime.now(),
          category: 'opportunity',
        ),
      );
    }

    return insights;
  }

  /// Génère des insights d'avertissement
  List<FinancialInsight> _generateWarningInsights(
    Map<String, dynamic> analysis,
  ) {
    final insights = <FinancialInsight>[];

    final expenseRate = analysis['expenseRate'] as double;
    final financialHealthScore = analysis['financialHealthScore'] as double;

    // Avertissement si taux de dépenses élevé
    if (expenseRate > 95) {
      insights.add(
        FinancialInsight(
          id: 'warning_001',
          title: '🚨 Taux de dépenses critique',
          description:
              'Vos dépenses représentent ${expenseRate.toStringAsFixed(1)}% de vos revenus, ce qui est très risqué.',
          type: 'warning',
          score: 95.0,
          actionableSteps: [
            'Réduisez immédiatement les dépenses non essentielles',
            'Cherchez des sources d\'économie urgentes',
            'Envisagez un revenu supplémentaire',
            'Consultez un conseiller financier si nécessaire',
          ],
          data: {
            'expenseRate': expenseRate,
            'criticalThreshold': 95.0,
            'riskLevel': 'high',
          },
          createdAt: DateTime.now(),
          category: 'warning',
        ),
      );
    }

    // Avertissement si score de santé financière faible
    if (financialHealthScore < 40) {
      insights.add(
        FinancialInsight(
          id: 'warning_002',
          title: '💔 Santé financière fragile',
          description:
              'Votre score de santé financière est de ${financialHealthScore.toStringAsFixed(1)}/100. Une action est nécessaire.',
          type: 'warning',
          score: 90.0,
          actionableSteps: [
            'Faites un bilan complet de vos finances',
            'Priorisez le remboursement des dettes',
            'Créez un budget strict et respectez-le',
            'Augmentez vos revenus si possible',
          ],
          data: {
            'healthScore': financialHealthScore,
            'recommendedScore': 70.0,
            'gap': 70.0 - financialHealthScore,
          },
          createdAt: DateTime.now(),
          category: 'warning',
        ),
      );
    }

    return insights;
  }

  /// Génère des insights de succès
  List<FinancialInsight> _generateSuccessInsights(
    Map<String, dynamic> analysis,
  ) {
    final insights = <FinancialInsight>[];

    final savingsRate = analysis['savingsRate'] as double;
    final financialHealthScore = analysis['financialHealthScore'] as double;

    // Célébrer un bon taux d'épargne
    if (savingsRate >= 20 && savingsRate <= 30) {
      insights.add(
        FinancialInsight(
          id: 'success_001',
          title: '🎯 Objectif d\'épargne atteint',
          description:
              'Excellent ! Votre taux d\'épargne de ${savingsRate.toStringAsFixed(1)}% est dans la fourchette idéale.',
          type: 'success',
          score: 85.0,
          actionableSteps: [
            'Continuez cette excellente habitude',
            'Explorez des investissements pour votre épargne',
            'Partagez votre expérience avec vos proches',
            'Fixez-vous de nouveaux objectifs financiers',
          ],
          data: {
            'savingsRate': savingsRate,
            'idealRange': [20.0, 30.0],
            'status': 'excellent',
          },
          createdAt: DateTime.now(),
          category: 'success',
        ),
      );
    }

    // Célébrer une bonne santé financière
    if (financialHealthScore >= 80) {
      insights.add(
        FinancialInsight(
          id: 'success_002',
          title: '🌟 Excellente santé financière',
          description:
              'Félicitations ! Votre score de santé financière de ${financialHealthScore.toStringAsFixed(1)}/100 est excellent.',
          type: 'success',
          score: 90.0,
          actionableSteps: [
            'Maintenez vos bonnes habitudes',
            'Aidez les autres à améliorer leurs finances',
            'Considérez des objectifs plus ambitieux',
            'Diversifiez vos investissements',
          ],
          data: {
            'healthScore': financialHealthScore,
            'status': 'excellent',
            'percentile': 90,
          },
          createdAt: DateTime.now(),
          category: 'success',
        ),
      );
    }

    return insights;
  }

  /// Analyse les dépenses quotidiennes
  Map<String, double> _analyzeDailySpending(
    List<Map<String, dynamic>> transactions,
  ) {
    final dailySpending = <String, double>{};

    for (final transaction in transactions) {
      final date = DateTime.parse(transaction['date']);
      final dayKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final amount = _readFiniteDouble(transaction['amount'], 'amount');

      dailySpending[dayKey] = (dailySpending[dayKey] ?? 0) + amount;
    }

    return dailySpending;
  }

  /// Calcule les dépenses de week-end
  double _calculateWeekendSpending(List<Map<String, dynamic>> transactions) {
    return transactions
        .where((t) {
          final date = DateTime.parse(t['date']);
          return date.weekday == DateTime.saturday ||
              date.weekday == DateTime.sunday;
        })
        .fold<double>(
          0,
          (sum, t) => sum + _readFiniteDouble(t['amount'], 'amount'),
        );
  }

  /// Calcule les dépenses de semaine
  double _calculateWeekdaySpending(List<Map<String, dynamic>> transactions) {
    return transactions
        .where((t) {
          final date = DateTime.parse(t['date']);
          return date.weekday >= DateTime.monday &&
              date.weekday <= DateTime.friday;
        })
        .fold<double>(
          0,
          (sum, t) => sum + _readFiniteDouble(t['amount'], 'amount'),
        );
  }

  /// Calcule le score de santé financière
  double _calculateFinancialHealthScore(Map<String, dynamic> analysis) {
    double score = 50.0; // Score de base

    // Taux d'épargne (30 points max)
    final savingsRate = analysis['savingsRate'] as double;
    if (savingsRate >= 20) {
      score += 30;
    } else if (savingsRate >= 10) {
      score += 20;
    } else if (savingsRate >= 5) {
      score += 10;
    }

    // Taux de dépenses (20 points max)
    final expenseRate = analysis['expenseRate'] as double;
    if (expenseRate <= 70) {
      score += 20;
    } else if (expenseRate <= 85) {
      score += 10;
    }

    // Diversification des dépenses (20 points max)
    final categoryBreakdown =
        analysis['categoryBreakdown'] as Map<String, double>;
    if (categoryBreakdown.length >= 5) {
      score += 20;
    } else if (categoryBreakdown.length >= 3) {
      score += 10;
    }

    // Stabilité des dépenses (20 points max)
    final maxTransaction = analysis['maxTransaction'] as double;
    final avgTransaction = analysis['avgTransaction'] as double;
    if (maxTransaction <= avgTransaction * 2) {
      score += 20;
    } else if (maxTransaction <= avgTransaction * 3) {
      score += 10;
    }

    // Revenu disponible (10 points max)
    final disposableIncome = analysis['disposableIncome'] as double;
    if (disposableIncome >= 50000) {
      score += 10;
    } else if (disposableIncome >= 20000) {
      score += 5;
    }

    return score.clamp(0.0, 100.0);
  }

  /// Insights par défaut
  List<FinancialInsight> _getDefaultInsights() {
    return [
      FinancialInsight(
        id: 'default_001',
        title: '📊 Commencez à suivre vos finances',
        description:
            'Enregistrez régulièrement vos transactions pour obtenir des insights personnalisés.',
        type: 'info',
        score: 70.0,
        actionableSteps: [
          'Enregistrez toutes vos dépenses',
          'Revoyez vos finances chaque semaine',
          'Fixez-vous des objectifs réalistes',
        ],
        data: {'type': 'getting_started'},
        createdAt: DateTime.now(),
        category: 'general',
      ),
    ];
  }

  /// Sauvegarde les insights
  Future<void> saveInsights(
    String userId,
    List<FinancialInsight> insights,
  ) async {
    throw UnsupportedError(
      'Les insights Premium sont générés et persistés exclusivement par le backend.',
    );
  }

  /// Charge les insights sauvegardés
  Future<List<FinancialInsight>> loadInsights(String userId) async {
    try {
      AppLogger.info('📂 Chargement des insights pour: $userId');

      // Implémenter le chargement depuis Firestore
      // Pour l'instant, retourner des insights par défaut
      return _getDefaultInsights();
    } catch (e) {
      AppLogger.error('❌ Erreur chargement insights', e, StackTrace.current);
      return _getDefaultInsights();
    }
  }

  /// Filtre les insights par type
  List<FinancialInsight> filterInsightsByType(
    List<FinancialInsight> insights,
    String type,
  ) {
    return insights.where((insight) => insight.type == type).toList();
  }

  /// Filtre les insights par catégorie
  List<FinancialInsight> filterInsightsByCategory(
    List<FinancialInsight> insights,
    String category,
  ) {
    return insights.where((insight) => insight.category == category).toList();
  }

  /// Obtient les insights les plus pertinents (score > 80)
  List<FinancialInsight> getTopInsights(List<FinancialInsight> insights) {
    return insights.where((insight) => insight.score >= 80).toList();
  }
}
