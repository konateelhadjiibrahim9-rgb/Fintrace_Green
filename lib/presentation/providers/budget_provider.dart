import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/repositories/firebase_budget_repository.dart';
import 'package:fin_trace/data/models/budget_model.dart';
import 'package:fin_trace/core/utils/monthly_budget_calculator.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/data/models/transaction_model.dart';

// Repository provider
final budgetRepositoryProvider = Provider((ref) {
  return FirebaseBudgetRepository();
});

// Budget refresh trigger (global refresh like transactions)
final budgetRefreshProvider =
    StateNotifierProvider<_BudgetRefreshNotifier, int>((ref) {
      return _BudgetRefreshNotifier();
    });

class _BudgetRefreshNotifier extends StateNotifier<int> {
  _BudgetRefreshNotifier() : super(0);

  void refresh() => state = state + 1;
}

// Budgets list provider
final budgetsProvider = FutureProvider.family<List<BudgetModel>, String>((
  ref,
  userId,
) async {
  ref.watch(budgetRefreshProvider);
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getBudgetsByUserId(userId);
});

// Budget with expense progress
class BudgetWithProgress {
  final BudgetModel budget;
  final double currentExpense;
  final double percentage;
  final bool isOverBudget;

  BudgetWithProgress({
    required this.budget,
    required this.currentExpense,
    required this.percentage,
    required this.isOverBudget,
  });
}

/// Calendar month used to calculate a budget. Month bounds are local calendar
/// values and are intentionally explicit so a refresh cannot silently change
/// the period while loading.
class BudgetPeriod {
  final int year;
  final int month;

  const BudgetPeriod(this.year, this.month) : assert(month >= 1 && month <= 12);

  factory BudgetPeriod.current([DateTime? now]) {
    final date = now ?? DateTime.now();
    return BudgetPeriod(date.year, date.month);
  }

  bool contains(DateTime date) {
    final local = date.toLocal();
    return local.year == year && local.month == month;
  }
}

class BudgetProgressQuery {
  final String userId;
  final BudgetPeriod period;

  const BudgetProgressQuery({required this.userId, required this.period});
}

// Budgets with progress provider
final budgetsWithProgressProvider =
    FutureProvider.family<List<BudgetWithProgress>, BudgetProgressQuery>((
      ref,
      query,
    ) async {
      final userId = query.userId;
      ref.watch(budgetRefreshProvider);
      // Rafraîchir aussi quand les transactions changent
      ref.watch(transactionRefreshProvider);

      final budgetsAsync = await ref.watch(budgetsProvider(userId).future);
      final unifiedService = ref.read(unifiedTransactionServiceProvider);

      // Récupérer toutes les transactions unifiées (bancaires + Mobile Money)
      final allUnifiedTransactions = await unifiedService.getAllTransactions(
        userId,
      );

      // La progression suit le mois calendaire local et inclut les dépenses
      // bancaires comme Mobile Money. Les erreurs de récupération remontent
      // jusqu'au provider et ne sont jamais converties en zéro dépense.
      final expensesByCategory = calculateCurrentMonthExpensesByCategory(
        allUnifiedTransactions.map(
          (transaction) => BudgetExpenseEntry(
            date: transaction.date,
            category: transaction.categoryName,
            amount: transaction.amount,
            isExpense: transaction.type == TransactionType.expense,
          ),
        ),
        now: DateTime.now(),
      );

      // Calculer les budgets avec leur progression
      List<BudgetWithProgress> budgetsWithProgress = [];
      for (final budget in budgetsAsync) {
        final categoryExpense = expensesByCategory[budget.category] ?? 0;
        final percentage = ((categoryExpense / budget.limitAmount * 100).clamp(
          0,
          100,
        )).toDouble();
        final isOverBudget = categoryExpense > budget.limitAmount;

        budgetsWithProgress.add(
          BudgetWithProgress(
            budget: budget,
            currentExpense: categoryExpense,
            percentage: percentage,
            isOverBudget: isOverBudget,
          ),
        );
      }

      return budgetsWithProgress;
    });

// Budget creation provider
final budgetCreationProvider =
    StateNotifierProvider<_BudgetCreationNotifier, AsyncValue<void>>((ref) {
      return _BudgetCreationNotifier(ref);
    });

class _BudgetCreationNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref ref;

  _BudgetCreationNotifier(this.ref) : super(const AsyncValue.data(null));

  Future<void> createBudget(BudgetModel budget) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(budgetRepositoryProvider);
      await repo.createBudget(budget);
      ref.read(budgetRefreshProvider.notifier).refresh();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      Error.throwWithStackTrace(e, st);
    }
  }

  Future<void> updateBudget(BudgetModel budget) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(budgetRepositoryProvider);
      await repo.updateBudget(budget);
      ref.read(budgetRefreshProvider.notifier).refresh();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      Error.throwWithStackTrace(e, st);
    }
  }

  Future<void> deleteBudget(String userId, String budgetId) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(budgetRepositoryProvider);
      await repo.deleteBudget(userId, budgetId);
      ref.read(budgetRefreshProvider.notifier).refresh();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      Error.throwWithStackTrace(e, st);
    }
  }
}
