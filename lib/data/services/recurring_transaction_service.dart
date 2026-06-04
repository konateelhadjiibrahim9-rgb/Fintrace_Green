import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/recurring_transaction_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';

class RecurringTransactionService {
  /// Generate actual transactions from recurring rules
  static List<TransactionModel> generateNextTransactions(
    List<RecurringTransactionModel> recurringTransactions, {
    int futureDays = 30,
  }) {
    final generated = <TransactionModel>[];
    final now = DateTime.now();
    final futureDate = now.add(Duration(days: futureDays));

    for (var recurring in recurringTransactions) {
      if (!recurring.isEnabled) continue;

      DateTime? nextDate = _calculateNextOccurrence(
        recurring.startDate,
        recurring.frequency,
        recurring.dayOfMonth,
        recurring.daysOfWeek,
        now,
      );

      while (nextDate != null && nextDate.isBefore(futureDate)) {
        // Check if within recurring window
        if (recurring.endDate == null ||
            nextDate.isBefore(recurring.endDate!)) {
          generated.add(
            TransactionModel(
              id: '${recurring.id}_${nextDate.millisecondsSinceEpoch}',
              userId: recurring.userId,
              accountId: '',
              toAccountId: null,
              title: recurring.title,
              description: recurring.description,
              amount: recurring.amount,
              type: recurring.type,
              category: recurring.category,
              source: null,
              date: Timestamp.fromDate(nextDate),
              createdAt: Timestamp.fromDate(now),
            ),
          );
        }

        // Calculate next occurrence
        nextDate = _getNextDate(
          nextDate,
          recurring.frequency,
          recurring.dayOfMonth,
          recurring.daysOfWeek,
        );
      }
    }

    return generated;
  }

  /// Calculate next occurrence date
  static DateTime? _calculateNextOccurrence(
    DateTime startDate,
    RecurrenceFrequency frequency,
    int? dayOfMonth,
    List<int>? daysOfWeek,
    DateTime after,
  ) {
    if (after.isBefore(startDate)) {
      return startDate;
    }

    switch (frequency) {
      case RecurrenceFrequency.daily:
        return after.add(const Duration(days: 1));
      case RecurrenceFrequency.weekly:
        if (daysOfWeek == null || daysOfWeek.isEmpty) return null;
        // Find next occurrence on one of the specified days
        var nextDate = after.add(const Duration(days: 1));
        while (!daysOfWeek.contains(nextDate.weekday)) {
          nextDate = nextDate.add(const Duration(days: 1));
        }
        return nextDate;
      case RecurrenceFrequency.biweekly:
        return after.add(const Duration(days: 14));
      case RecurrenceFrequency.monthly:
        if (dayOfMonth == null) return null;
        var next = DateTime(after.year, after.month, dayOfMonth);
        if (next.isBefore(after) || next.day != dayOfMonth) {
          next = DateTime(after.year, after.month + 1, dayOfMonth);
        }
        return next;
      case RecurrenceFrequency.quarterly:
        return after.add(const Duration(days: 91));
      case RecurrenceFrequency.yearly:
        return after.add(const Duration(days: 365));
    }
  }

  /// Get next date for iteration
  static DateTime? _getNextDate(
    DateTime current,
    RecurrenceFrequency frequency,
    int? dayOfMonth,
    List<int>? daysOfWeek,
  ) {
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return current.add(const Duration(days: 1));
      case RecurrenceFrequency.weekly:
        return current.add(const Duration(days: 7));
      case RecurrenceFrequency.biweekly:
        return current.add(const Duration(days: 14));
      case RecurrenceFrequency.monthly:
        if (dayOfMonth == null) return null;
        var next = DateTime(current.year, current.month + 1, dayOfMonth);
        if (next.day != dayOfMonth) {
          // Handle months with fewer days
          next = DateTime(
            current.year,
            current.month + 2,
            1,
          ).subtract(const Duration(days: 1));
        }
        return next;
      case RecurrenceFrequency.quarterly:
        return current.add(const Duration(days: 91));
      case RecurrenceFrequency.yearly:
        return current.add(const Duration(days: 365));
    }
  }

  /// Check if transaction matches recurring pattern
  static bool matchesRecurringPattern(
    TransactionModel transaction,
    RecurringTransactionModel recurring,
  ) {
    if (transaction.amount != recurring.amount) return false;
    if (transaction.type != recurring.type) return false;
    if (transaction.description != recurring.description) return false;

    return true;
  }

  /// Get statistics on recurring transactions
  static Map<String, dynamic> getRecurringStats(
    List<RecurringTransactionModel> recurring,
  ) {
    double totalMonthlyAmount = 0;
    double totalIncome = 0;
    double totalExpense = 0;

    for (var r in recurring.where((t) => t.isEnabled)) {
      final monthlyCount = _getMonthlyOccurrences(r.frequency);
      final amount = r.amount * monthlyCount;

      if (r.type == TransactionType.income) {
        totalIncome += amount;
      } else {
        totalExpense += amount;
      }
      totalMonthlyAmount += amount;
    }

    return {
      'totalMonthlyAmount': totalMonthlyAmount,
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'balance': totalIncome - totalExpense,
      'count': recurring.where((t) => t.isEnabled).length,
    };
  }

  /// Get monthly occurrences count for frequency
  static double _getMonthlyOccurrences(RecurrenceFrequency frequency) {
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return 30;
      case RecurrenceFrequency.weekly:
        return 4.33;
      case RecurrenceFrequency.biweekly:
        return 2.17;
      case RecurrenceFrequency.monthly:
        return 1;
      case RecurrenceFrequency.quarterly:
        return 0.33;
      case RecurrenceFrequency.yearly:
        return 0.083;
    }
  }
}
