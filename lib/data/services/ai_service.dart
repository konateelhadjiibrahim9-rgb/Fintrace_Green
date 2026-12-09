import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'dart:math';

class AIService {
  Future<List<AIInsightModel>> generateInsights({
    required String userId,
    required List<TransactionModel> transactions,
    required Map<String, double> budgets,
  }) async {
    final insights = <AIInsightModel>[];

    try {
      insights.addAll(await _analyzeSpendingPatterns(userId, transactions));
      insights.addAll(await _analyzeBudgetUsage(userId, transactions, budgets));
      insights.addAll(await _detectAnomalies(userId, transactions));
      insights.addAll(
        await _generateSavingsRecommendations(userId, transactions),
      );
    } catch (e, st) {
      AppLogger.error('Erreur génération insights IA', e, st);
      rethrow;
    }

    return insights;
  }

  Future<List<AIInsightModel>> _analyzeSpendingPatterns(
    String userId,
    List<TransactionModel> transactions,
  ) async {
    final insights = <AIInsightModel>[];

    final expenseTransactions = transactions
        .where((t) => t.type == TransactionType.expense)
        .toList();

    if (expenseTransactions.isEmpty) return insights;

    final categoryTotals = <String, double>{};
    for (var transaction in expenseTransactions) {
      categoryTotals[transaction.category] =
          (categoryTotals[transaction.category] ?? 0) + transaction.amount;
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sortedCategories.isNotEmpty) {
      final topCategory = sortedCategories.first;
      final totalExpenses = categoryTotals.values.fold(0.0, (a, b) => a + b);
      final percentage = (topCategory.value / totalExpenses * 100).round();

      if (percentage > 40) {
        insights.add(
          AIInsightModel(
            id: '',
            userId: userId,
            type: InsightType.spending,
            priority: InsightPriority.high,
            title: 'Concentration des dépenses',
            description:
                '$percentage% de vos dépenses sont dans la catégorie "${topCategory.key}". '
                'Diversifier vos dépenses pourrait améliorer votre équilibre financier.',
            data: {
              'category': topCategory.key,
              'amount': topCategory.value,
              'percentage': percentage,
            },
            actionableSteps: [
              'Analysez vos dépenses dans cette catégorie',
              'Identifiez les dépenses non essentielles',
              'Fixez-vous un budget mensuel pour cette catégorie',
            ],
            potentialSavings: topCategory.value * 0.15,
            createdAt: DateTime.now(),
            isRead: false,
            isDismissed: false,
          ),
        );
      }
    }

    return insights;
  }

  Future<List<AIInsightModel>> _analyzeBudgetUsage(
    String userId,
    List<TransactionModel> transactions,
    Map<String, double> budgets,
  ) async {
    final insights = <AIInsightModel>[];

    final now = DateTime.now();
    final currentMonthTransactions = transactions
        .where(
          (t) =>
              t.date.toDate().year == now.year &&
              t.date.toDate().month == now.month &&
              t.type == TransactionType.expense,
        )
        .toList();

    final categorySpending = <String, double>{};
    for (var transaction in currentMonthTransactions) {
      categorySpending[transaction.category] =
          (categorySpending[transaction.category] ?? 0) + transaction.amount;
    }

    for (var entry in budgets.entries) {
      final category = entry.key;
      final budget = entry.value;
      final spent = categorySpending[category] ?? 0;
      final percentage = (spent / budget * 100).round();

      if (percentage >= 90 && percentage < 100) {
        insights.add(
          AIInsightModel(
            id: '',
            userId: userId,
            type: InsightType.alert,
            priority: InsightPriority.high,
            title: 'Budget presque atteint',
            description:
                'Vous avez utilisé $percentage% de votre budget "$category". '
                'Il reste ${budget - spent} FCFA pour ce mois.',
            data: {
              'category': category,
              'budget': budget,
              'spent': spent,
              'percentage': percentage,
            },
            actionableSteps: [
              'Limitez vos dépenses dans cette catégorie',
              'Reportez les achats non urgents au mois prochain',
            ],
            potentialSavings: null,
            createdAt: DateTime.now(),
            isRead: false,
            isDismissed: false,
          ),
        );
      } else if (percentage >= 100) {
        insights.add(
          AIInsightModel(
            id: '',
            userId: userId,
            type: InsightType.alert,
            priority: InsightPriority.critical,
            title: 'Budget dépassé',
            description:
                'Vous avez dépassé votre budget "$category" de ${spent - budget} FCFA ($percentage%).',
            data: {
              'category': category,
              'budget': budget,
              'spent': spent,
              'percentage': percentage,
              'overspent': spent - budget,
            },
            actionableSteps: [
              'Arrêtez immédiatement les dépenses dans cette catégorie',
              'Révisez votre budget pour le mois prochain',
              'Identifiez les dépenses qui ont causé le dépassement',
            ],
            potentialSavings: null,
            createdAt: DateTime.now(),
            isRead: false,
            isDismissed: false,
          ),
        );
      }
    }

    return insights;
  }

  Future<List<AIInsightModel>> _detectAnomalies(
    String userId,
    List<TransactionModel> transactions,
  ) async {
    final insights = <AIInsightModel>[];

    if (transactions.length < 10) return insights;

    final expenseTransactions = transactions
        .where((t) => t.type == TransactionType.expense)
        .toList();

    if (expenseTransactions.isEmpty) return insights;

    final amounts = expenseTransactions.map((t) => t.amount).toList();
    final average = amounts.reduce((a, b) => a + b) / amounts.length;
    final variance =
        amounts.map((x) => pow(x - average, 2)).reduce((a, b) => a + b) /
        amounts.length;
    final stdDev = sqrt(variance);

    for (var transaction in expenseTransactions.take(5)) {
      if (transaction.amount > average + (2 * stdDev)) {
        insights.add(
          AIInsightModel(
            id: '',
            userId: userId,
            type: InsightType.alert,
            priority: InsightPriority.medium,
            title: 'Dépense inhabituelle détectée',
            description:
                'Une dépense de ${transaction.amount} FCFA dans "${transaction.category}" '
                'est significativement plus élevée que votre moyenne (${average.round()} FCFA).',
            data: {
              'transactionId': transaction.id,
              'amount': transaction.amount,
              'category': transaction.category,
              'average': average,
              'deviation': transaction.amount - average,
            },
            actionableSteps: [
              'Vérifiez si cette dépense était planifiée',
              'Assurez-vous qu\'il ne s\'agit pas d\'une erreur',
              'Ajustez votre budget si nécessaire',
            ],
            potentialSavings: null,
            createdAt: DateTime.now(),
            isRead: false,
            isDismissed: false,
          ),
        );
        break;
      }
    }

    return insights;
  }

  Future<List<AIInsightModel>> _generateSavingsRecommendations(
    String userId,
    List<TransactionModel> transactions,
  ) async {
    final insights = <AIInsightModel>[];

    final now = DateTime.now();
    final lastMonthTransactions = transactions
        .where(
          (t) =>
              t.date.toDate().isAfter(now.subtract(const Duration(days: 30))) &&
              t.type == TransactionType.expense,
        )
        .toList();

    if (lastMonthTransactions.isEmpty) return insights;

    final categoryFrequency = <String, int>{};
    final categoryTotal = <String, double>{};

    for (var transaction in lastMonthTransactions) {
      categoryFrequency[transaction.category] =
          (categoryFrequency[transaction.category] ?? 0) + 1;
      categoryTotal[transaction.category] =
          (categoryTotal[transaction.category] ?? 0) + transaction.amount;
    }

    final frequentCategories =
        categoryFrequency.entries.where((e) => e.value >= 5).toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    if (frequentCategories.isNotEmpty) {
      final category = frequentCategories.first;
      final total = categoryTotal[category.key] ?? 0;
      final potentialSavings = total * 0.20;

      insights.add(
        AIInsightModel(
          id: '',
          userId: userId,
          type: InsightType.recommendation,
          priority: InsightPriority.medium,
          title: 'Opportunité d\'économie',
          description:
              'Vous avez ${category.value} transactions dans "${category.key}" ce mois. '
              'En réduisant ces dépenses de 20%, vous pourriez économiser ${potentialSavings.round()} FCFA.',
          data: {
            'category': category.key,
            'frequency': category.value,
            'total': total,
          },
          actionableSteps: [
            'Recherchez des alternatives moins coûteuses',
            'Regroupez vos achats pour réduire les frais',
            'Utilisez les offres partenaires disponibles',
          ],
          potentialSavings: potentialSavings,
          createdAt: DateTime.now(),
          isRead: false,
          isDismissed: false,
        ),
      );
    }

    return insights;
  }

  Future<FinancialPrediction> predictNextMonth({
    required String userId,
    required List<TransactionModel> transactions,
  }) async {
    final now = DateTime.now();
    final lastThreeMonths = transactions
        .where(
          (t) =>
              t.date.toDate().isAfter(now.subtract(const Duration(days: 90))),
        )
        .toList();

    if (lastThreeMonths.isEmpty) {
      return FinancialPrediction(
        userId: userId,
        predictionDate: DateTime(now.year, now.month + 1, 1),
        predictedBalance: 0,
        predictedIncome: 0,
        predictedExpenses: 0,
        categoryPredictions: {},
        confidence: 0,
        assumptions: ['Données insuffisantes pour une prédiction fiable'],
      );
    }

    final incomeTransactions = lastThreeMonths
        .where((t) => t.type == TransactionType.income)
        .toList();
    final expenseTransactions = lastThreeMonths
        .where((t) => t.type == TransactionType.expense)
        .toList();

    final avgIncome = incomeTransactions.isEmpty
        ? 0.0
        : incomeTransactions.map((t) => t.amount).reduce((a, b) => a + b) / 3;
    final avgExpenses = expenseTransactions.isEmpty
        ? 0.0
        : expenseTransactions.map((t) => t.amount).reduce((a, b) => a + b) / 3;

    final categoryPredictions = <String, double>{};
    final categoryTotals = <String, double>{};

    for (var transaction in expenseTransactions) {
      categoryTotals[transaction.category] =
          (categoryTotals[transaction.category] ?? 0) + transaction.amount;
    }

    for (var entry in categoryTotals.entries) {
      categoryPredictions[entry.key] = entry.value / 3;
    }

    final confidence = min(lastThreeMonths.length / 50.0, 1.0);

    return FinancialPrediction(
      userId: userId,
      predictionDate: DateTime(now.year, now.month + 1, 1),
      predictedBalance: avgIncome - avgExpenses,
      predictedIncome: avgIncome,
      predictedExpenses: avgExpenses,
      categoryPredictions: categoryPredictions,
      confidence: confidence,
      assumptions: [
        'Basé sur les 3 derniers mois',
        'Suppose des habitudes de dépenses similaires',
        'Ne prend pas en compte les événements exceptionnels',
      ],
    );
  }

  Future<List<SpendingPattern>> analyzeSpendingPatterns({
    required List<TransactionModel> transactions,
  }) async {
    final patterns = <SpendingPattern>[];

    final expenseTransactions = transactions
        .where((t) => t.type == TransactionType.expense)
        .toList();

    if (expenseTransactions.isEmpty) return patterns;

    final categoryData = <String, List<TransactionModel>>{};
    for (var transaction in expenseTransactions) {
      categoryData.putIfAbsent(transaction.category, () => []).add(transaction);
    }

    for (var entry in categoryData.entries) {
      final categoryTransactions = entry.value;
      final amounts = categoryTransactions.map((t) => t.amount).toList();
      final avgAmount = amounts.reduce((a, b) => a + b) / amounts.length;

      final dates = categoryTransactions.map((t) => t.date.toDate()).toList()
        ..sort();

      String trend = 'stable';
      if (categoryTransactions.length >= 3) {
        final recent = categoryTransactions
            .where(
              (t) => t.date.toDate().isAfter(
                DateTime.now().subtract(const Duration(days: 30)),
              ),
            )
            .toList();
        final older = categoryTransactions
            .where(
              (t) => t.date.toDate().isBefore(
                DateTime.now().subtract(const Duration(days: 30)),
              ),
            )
            .toList();

        if (recent.isNotEmpty && older.isNotEmpty) {
          final recentAvg =
              recent.map((t) => t.amount).reduce((a, b) => a + b) /
              recent.length;
          final olderAvg =
              older.map((t) => t.amount).reduce((a, b) => a + b) / older.length;

          if (recentAvg > olderAvg * 1.2) {
            trend = 'increasing';
          } else if (recentAvg < olderAvg * 0.8) {
            trend = 'decreasing';
          }
        }
      }

      patterns.add(
        SpendingPattern(
          category: entry.key,
          averageAmount: avgAmount,
          frequency: categoryTransactions.length,
          trend: trend,
          occurrences: dates,
        ),
      );
    }

    patterns.sort((a, b) => b.frequency.compareTo(a.frequency));
    return patterns;
  }

  Future<List<AIRecommendation>> generateRecommendations({
    required String userId,
    required List<TransactionModel> transactions,
    required Map<String, double> budgets,
  }) async {
    final recommendations = <AIRecommendation>[];

    final patterns = await analyzeSpendingPatterns(transactions: transactions);

    for (var pattern in patterns.take(3)) {
      if (pattern.trend == 'increasing') {
        recommendations.add(
          AIRecommendation(
            title: 'Contrôlez vos dépenses en ${pattern.category}',
            description:
                'Vos dépenses dans cette catégorie sont en hausse. '
                'Moyenne actuelle: ${pattern.averageAmount.round()} FCFA.',
            category: pattern.category,
            potentialSavings: pattern.averageAmount * 0.15,
            priority: 2,
            steps: [
              'Fixez un plafond mensuel',
              'Cherchez des alternatives moins coûteuses',
              'Suivez vos dépenses quotidiennement',
            ],
          ),
        );
      }
    }

    final totalExpenses = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);

    if (totalExpenses > 0) {
      recommendations.add(
        AIRecommendation(
          title: 'Règle des 50/30/20',
          description:
              'Appliquez la règle 50% besoins, 30% envies, 20% épargne '
              'pour une meilleure gestion financière.',
          category: 'Général',
          potentialSavings: totalExpenses * 0.20,
          priority: 1,
          steps: [
            'Catégorisez vos dépenses',
            'Identifiez vos besoins essentiels',
            'Automatisez votre épargne',
          ],
        ),
      );
    }

    return recommendations;
  }
}
