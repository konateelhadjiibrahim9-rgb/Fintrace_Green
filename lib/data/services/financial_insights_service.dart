import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:intl/intl.dart';

class FinancialInsightsService {
  /// Analyze spending patterns
  static Map<String, dynamic> analyzeSpending(
    List<TransactionModel> transactions,
    DateTime startDate,
    DateTime endDate,
  ) {
    final periodTransactions = transactions
        .where(
          (t) =>
              t.date.toDate().isAfter(startDate) &&
              t.date.toDate().isBefore(endDate),
        )
        .toList();

    final byCategory = <String, double>{};
    final byMonth = <String, double>{};

    double totalIncome = 0;
    double totalExpense = 0;

    for (var transaction in periodTransactions) {
      if (transaction.type == TransactionType.income) {
        totalIncome += transaction.amount;
      } else {
        totalExpense += transaction.amount;
        byCategory[transaction.category] =
            (byCategory[transaction.category] ?? 0) + transaction.amount;
      }

      final monthKey = DateFormat('yyyy-MM').format(transaction.date.toDate());
      if (transaction.type == TransactionType.expense) {
        byMonth[monthKey] = (byMonth[monthKey] ?? 0) + transaction.amount;
      }
    }

    // Sort categories by expense
    final topCategories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'balance': totalIncome - totalExpense,
      'topCategories': topCategories.take(5).map((e) {
        return {
          'category': e.key,
          'amount': e.value,
          'percentage': (e.value / totalExpense * 100).toStringAsFixed(1),
        };
      }).toList(),
      'byMonth': byMonth,
      'transactionCount': periodTransactions.length,
    };
  }

  /// Generate insights/alerts
  static List<Map<String, dynamic>> generateInsights(
    List<TransactionModel> transactions,
    List<AccountModel> accounts,
  ) {
    final insights = <Map<String, dynamic>>[];

    // Low balance alert
    for (var account in accounts) {
      final thresholdPercentage = account.initialBalance * 0.2; // 20%
      if (account.currentBalance < thresholdPercentage) {
        insights.add({
          'type': 'WARNING',
          'title': 'Solde bas',
          'message': '${account.name}: ${account.currentBalance} FCFA',
          'icon': '⚠️',
        });
      }
    }

    // High spending alert
    final lastMonth = transactions
        .where(
          (t) =>
              t.date.toDate().isAfter(
                DateTime.now().subtract(const Duration(days: 30)),
              ) &&
              t.type == TransactionType.expense,
        )
        .fold<double>(0, (sum, t) => sum + t.amount);

    if (lastMonth > 500000) {
      insights.add({
        'type': 'WARNING',
        'title': 'Dépenses élevées',
        'message': '${lastMonth.toStringAsFixed(0)} FCFA ce mois',
        'icon': '💸',
      });
    }

    // Budget projection
    final currentMonthSpending = transactions
        .where(
          (t) =>
              t.date.toDate().month == DateTime.now().month &&
              t.date.toDate().year == DateTime.now().year &&
              t.type == TransactionType.expense,
        )
        .fold<double>(0, (sum, t) => sum + t.amount);

    final daysLeft = DateTime(
      DateTime.now().year,
      DateTime.now().month + 1,
      0,
    ).difference(DateTime.now()).inDays;

    final dailyRate = daysLeft > 0 ? currentMonthSpending / (30 - daysLeft) : 0;
    final projectedMonth = currentMonthSpending + (dailyRate * daysLeft);

    insights.add({
      'type': 'INFO',
      'title': 'Projection mensuelle',
      'message': '~${projectedMonth.toStringAsFixed(0)} FCFA',
      'icon': '📊',
    });

    return insights;
  }

  /// Get spending trend (increasing/decreasing)
  static Map<String, dynamic> getSpendingTrend(
    List<TransactionModel> transactions,
  ) {
    final now = DateTime.now();
    final lastMonth = transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.toDate().isAfter(now.subtract(const Duration(days: 30))),
        )
        .fold<double>(0, (sum, t) => sum + t.amount);

    final twoMonthsAgo = transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.toDate().isAfter(now.subtract(const Duration(days: 30))) &&
              t.date.toDate().isBefore(now),
        )
        .fold<double>(0, (sum, t) => sum + t.amount);

    final percentageChange = twoMonthsAgo > 0
        ? ((lastMonth - twoMonthsAgo) / twoMonthsAgo * 100)
        : 0;

    return {
      'lastMonth': lastMonth,
      'previousMonth': twoMonthsAgo,
      'percentageChange': percentageChange,
      'trend': percentageChange > 0 ? 'UP' : 'DOWN',
    };
  }
}
