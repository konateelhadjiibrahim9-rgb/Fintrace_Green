import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/data/services/ai_service.dart';
import 'package:fin_trace/data/services/ai_analysis_api_service.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:fin_trace/data/services/premium_ai_api_service.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';

class AIAuthenticationRequiredException implements Exception {
  const AIAuthenticationRequiredException();

  @override
  String toString() => 'Une session utilisateur est nécessaire.';
}

final aiServiceProvider = Provider<AIService>((ref) {
  return AIService();
});

final aiAnalysisApiServiceProvider = Provider<AiAnalysisApiService>((ref) {
  return AiAnalysisApiService();
});

Future<String> _requireAuthenticatedUserId(Ref ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) throw const AIAuthenticationRequiredException();
  return user.uid;
}

final premiumAIAPIServiceProvider = Provider<PremiumAIAPIService>((ref) {
  return PremiumAIAPIService(ApiClient());
});

final aiInsightsProvider = FutureProvider.autoDispose<List<AIInsightModel>>((
  ref,
) async {
  final userId = await _requireAuthenticatedUserId(ref);
  final aiService = ref.watch(aiServiceProvider);
  final remoteAiService = ref.watch(aiAnalysisApiServiceProvider);

  try {
    final remoteInsights = await remoteAiService.generateBudgetInsights(userId);
    if (remoteInsights.isNotEmpty) return remoteInsights;
  } catch (error) {
    remoteAiService.logFallback(error);
  }

  final transactions = await ref.watch(
    unifiedTransactionsProvider(userId).future,
  );
  final budgets = await ref.watch(budgetsProvider(userId).future);

  final budgetMap = <String, double>{
    for (final budget in budgets) budget.category: budget.limitAmount,
  };

  return aiService.generateInsights(
    userId: userId,
    transactions: UnifiedTransaction.toClassicTransactions(transactions),
    budgets: budgetMap,
  );
});

final financialPredictionProvider =
    FutureProvider.autoDispose<FinancialPrediction?>((ref) async {
      final userId = await _requireAuthenticatedUserId(ref);
      final transactions = await ref.watch(
        unifiedTransactionsProvider(userId).future,
      );
      if (transactions.isEmpty) return null;

      final aiService = ref.watch(aiServiceProvider);
      return aiService.predictNextMonth(
        userId: userId,
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
      );
    });

final spendingPatternsProvider =
    FutureProvider.autoDispose<List<SpendingPattern>>((ref) async {
      final userId = await _requireAuthenticatedUserId(ref);
      final aiService = ref.watch(aiServiceProvider);
      final transactions = await ref.watch(
        unifiedTransactionsProvider(userId).future,
      );

      return aiService.analyzeSpendingPatterns(
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
      );
    });

final aiRecommendationsProvider =
    FutureProvider.autoDispose<List<AIRecommendation>>((ref) async {
      final userId = await _requireAuthenticatedUserId(ref);
      final transactions = await ref.watch(
        unifiedTransactionsProvider(userId).future,
      );
      final budgets = await ref.watch(budgetsProvider(userId).future);

      final budgetMap = <String, double>{
        for (final budget in budgets) budget.category: budget.limitAmount,
      };

      final aiService = ref.watch(aiServiceProvider);
      return aiService.generateRecommendations(
        userId: userId,
        transactions: UnifiedTransaction.toClassicTransactions(transactions),
        budgets: budgetMap,
      );
    });
