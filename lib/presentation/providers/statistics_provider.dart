import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

// Modèle de statistiques
class Statistics {
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final Map<String, double> expensesByCategory;
  final Map<String, double> incomeBySource;
  final double averageTransaction;

  Statistics({
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
    required this.expensesByCategory,
    required this.incomeBySource,
    required this.averageTransaction,
  });
}

// Provider pour les statistiques
final statisticsProvider = FutureProvider((ref) async {
  // Écoute le refresh notifier
  ref.watch(transactionRefreshProvider);

  final authState = ref.watch(firebaseAuthProvider);
  final transactionsAsync = ref.watch(recentTransactionsProvider);

  final user = authState.maybeWhen(data: (user) => user, orElse: () => null);

  if (user == null) {
    return Statistics(
      totalIncome: 0,
      totalExpense: 0,
      balance: 0,
      expensesByCategory: {},
      incomeBySource: {},
      averageTransaction: 0,
    );
  }

  return transactionsAsync.when(
    data: (transactions) {
      double totalIncome = 0;
      double totalExpense = 0;
      final expensesByCategory = <String, double>{};
      final incomeBySource = <String, double>{};

      for (var transaction in transactions) {
        if (transaction.type == TransactionType.income) {
          totalIncome += transaction.amount;
          final source = transaction.categoryName ?? 'Autre';
          incomeBySource[source] =
              (incomeBySource[source] ?? 0) + transaction.amount;
        } else if (transaction.type == TransactionType.expense) {
          totalExpense += transaction.amount;
          final category = transaction.categoryName ?? 'Autre';
          expensesByCategory[category] =
              (expensesByCategory[category] ?? 0) + transaction.amount;
        }
      }

      final balance = totalIncome - totalExpense;
      final averageTransaction = transactions.isEmpty
          ? 0.0
          : transactions.map((t) => t.amount).reduce((a, b) => a + b) /
                transactions.length;

      AppLogger.info(
        '📊 Statistiques calculées: Revenu=$totalIncome, Dépense=$totalExpense, Solde=$balance',
      );

      return Statistics(
        totalIncome: totalIncome,
        totalExpense: totalExpense,
        balance: balance,
        expensesByCategory: expensesByCategory,
        incomeBySource: incomeBySource,
        averageTransaction: averageTransaction,
      );
    },
    loading: () => Statistics(
      totalIncome: 0,
      totalExpense: 0,
      balance: 0,
      expensesByCategory: {},
      incomeBySource: {},
      averageTransaction: 0,
    ),
    error: (error, stackTrace) => Statistics(
      totalIncome: 0,
      totalExpense: 0,
      balance: 0,
      expensesByCategory: {},
      incomeBySource: {},
      averageTransaction: 0,
    ),
  );
});
