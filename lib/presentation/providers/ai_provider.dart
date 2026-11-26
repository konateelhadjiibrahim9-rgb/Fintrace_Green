import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/data/services/ai_service.dart';
import 'package:fin_trace/data/services/ai_analysis_api_service.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';

final aiServiceProvider = Provider<AIService>((ref) {
  return AIService();
});

final aiAnalysisApiServiceProvider = Provider<AiAnalysisApiService>((ref) {
  return AiAnalysisApiService();
});

final aiInsightsProvider = FutureProvider.autoDispose<List<AIInsightModel>>((
  ref,
) async {
  final authState = ref.watch(firebaseAuthProvider);

  return authState.when(
    data: (user) async {
      if (user == null) return [];

      final aiService = ref.watch(aiServiceProvider);
      final remoteAiService = ref.watch(aiAnalysisApiServiceProvider);

      // The protected API is preferred when Vertex AI is enabled. It derives
      // context server-side from the Firebase token. The deterministic local
      // analysis remains the safe offline/degraded-mode fallback.
      try {
        final remoteInsights = await remoteAiService.generateBudgetInsights(
          user.uid,
        );
        if (remoteInsights.isNotEmpty) return remoteInsights;
      } catch (error) {
        remoteAiService.logFallback(error);
      }

      final transactionsAsync = await ref.watch(
        recentTransactionsProvider.future,
      );
      final budgetsAsync = await ref.watch(budgetsProvider(user.uid).future);
      final budgetMap = <String, double>{
        for (final budget in budgetsAsync) budget.category: budget.limitAmount,
      };

      return aiService.generateInsights(
        userId: user.uid,
        transactions: UnifiedTransaction.toClassicTransactions(
          transactionsAsync,
        ),
        budgets: budgetMap,
      );
    },
    loading: () => [],
    error: (error, stackTrace) => [],
  );
});

final financialPredictionProvider =
    FutureProvider.autoDispose<FinancialPrediction?>((ref) async {
      final authState = ref.watch(firebaseAuthProvider);

      return authState.when(
        data: (user) async {
          if (user == null) return null;

          final aiService = ref.watch(aiServiceProvider);
          final transactions = await ref.watch(
            recentTransactionsProvider.future,
          );

          return await aiService.predictNextMonth(
            userId: user.uid,
            transactions: UnifiedTransaction.toClassicTransactions(
              transactions,
            ),
          );
        },
        loading: () => null,
        error: (error, stackTrace) => null,
      );
    });

final spendingPatternsProvider =
    FutureProvider.autoDispose<List<SpendingPattern>>((ref) async {
      final aiService = ref.watch(aiServiceProvider);
      final transactions = await ref.watch(recentTransactionsProvider.future);

      return await aiService.analyzeSpendingPatterns(
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
      );
    });

final aiRecommendationsProvider =
    FutureProvider.autoDispose<List<AIRecommendation>>((ref) async {
      final authState = ref.watch(firebaseAuthProvider);

      return authState.when(
        data: (user) async {
          if (user == null) return [];

          final aiService = ref.watch(aiServiceProvider);
          final transactions = await ref.watch(
            recentTransactionsProvider.future,
          );
          final budgets = await ref.watch(budgetsProvider(user.uid).future);

          final budgetMap = <String, double>{};
          for (var budget in budgets) {
            budgetMap[budget.category] = budget.limitAmount;
          }

          return await aiService.generateRecommendations(
            userId: user.uid,
            transactions: UnifiedTransaction.toClassicTransactions(
              transactions,
            ),
            budgets: budgetMap,
          );
        },
        loading: () => [],
        error: (error, stackTrace) => [],
      );
    });
