import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/data/services/ai_service.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:fin_trace/data/services/premium_ai_api_service.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

final aiServiceProvider = Provider<AIService>((ref) {
  return AIService();
});

final premiumAIAPIServiceProvider = Provider<PremiumAIAPIService>((ref) {
  return PremiumAIAPIService(ApiClient());
});

final aiInsightsProvider = FutureProvider.autoDispose<List<AIInsightModel>>((
  ref,
) async {
  final user = ref.watch(firebaseAuthProvider).requireValue;
  if (user == null) return [];
  final aiService = ref.watch(aiServiceProvider);
  final transactionsAsync = await ref.watch(
    unifiedTransactionsProvider(user.uid).future,
  );
  final budgetsAsync = await ref.watch(budgetsProvider(user.uid).future);

  final budgetMap = <String, double>{};
  for (var budget in budgetsAsync) {
    budgetMap[budget.category] = budget.limitAmount;
  }

  final classicTransactions = UnifiedTransaction.toClassicTransactions(
    transactionsAsync,
  );
  final period = BudgetPeriod.current();
  final periodTransactions = classicTransactions
      .where((transaction) => period.contains(transaction.date.toDate()))
      .toList();
  try {
    final result = await ref
        .watch(premiumAIAPIServiceProvider)
        .analyzeBudget(
          transactions: periodTransactions
              .map(
                (transaction) => {
                  'date': transaction.date.toDate().toIso8601String(),
                  'type': transaction.type.name,
                  'category': transaction.category,
                  'amount': transaction.amount,
                },
              )
              .toList(),
          budgets: budgetMap,
          year: period.year,
          month: period.month,
        );
    final recommendations = result['recommendations'];
    if (recommendations is List) {
      return recommendations
          .whereType<String>()
          .map(
            (description) => AIInsightModel(
              id: '',
              userId: user.uid,
              type: InsightType.recommendation,
              priority: InsightPriority.medium,
              title: 'Conseil budgétaire',
              description: description,
              data: result,
              actionableSteps: const [],
              potentialSavings: null,
              createdAt: DateTime.now(),
              isRead: false,
              isDismissed: false,
            ),
          )
          .toList();
    }
  } catch (error) {
    if (PremiumAIAPIService.isAuthenticationFailure(error)) rethrow;
    AppLogger.warning('API IA indisponible, calcul local utilisé.');
  }
  return await aiService.generateInsights(
    userId: user.uid,
    transactions: classicTransactions,
    budgets: budgetMap,
  );
});

final financialPredictionProvider =
    FutureProvider.autoDispose<FinancialPrediction?>((ref) async {
      final user = ref.watch(firebaseAuthProvider).requireValue;
      if (user == null) return null;
      final aiService = ref.watch(aiServiceProvider);
      final transactions = await ref.watch(
        unifiedTransactionsProvider(user.uid).future,
      );

      return await aiService.predictNextMonth(
        userId: user.uid,
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
      );
    });

final spendingPatternsProvider =
    FutureProvider.autoDispose<List<SpendingPattern>>((ref) async {
      final user = ref.watch(firebaseAuthProvider).requireValue;
      if (user == null) return [];
      final aiService = ref.watch(aiServiceProvider);
      final transactions = await ref.watch(
        unifiedTransactionsProvider(user.uid).future,
      );

      return await aiService.analyzeSpendingPatterns(
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
      );
    });

final aiRecommendationsProvider =
    FutureProvider.autoDispose<List<AIRecommendation>>((ref) async {
      final user = ref.watch(firebaseAuthProvider).requireValue;
      if (user == null) return [];
      final aiService = ref.watch(aiServiceProvider);
      final transactions = await ref.watch(
        unifiedTransactionsProvider(user.uid).future,
      );
      final budgets = await ref.watch(budgetsProvider(user.uid).future);

      final budgetMap = <String, double>{};
      for (var budget in budgets) {
        budgetMap[budget.category] = budget.limitAmount;
      }

      return await aiService.generateRecommendations(
        userId: user.uid,
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
        budgets: budgetMap,
      );
    });
