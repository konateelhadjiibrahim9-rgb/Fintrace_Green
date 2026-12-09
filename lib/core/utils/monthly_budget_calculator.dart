class BudgetExpenseEntry {
  const BudgetExpenseEntry({
    required this.date,
    required this.category,
    required this.amount,
    required this.isExpense,
  });

  final DateTime date;
  final String? category;
  final double amount;
  final bool isExpense;
}

/// Returns the expense totals by category for the current local calendar month.
/// Transaction instants are converted to local time before checking the month,
/// so a UTC timestamp near midnight follows the user's displayed calendar date.
Map<String, double> calculateCurrentMonthExpensesByCategory(
  Iterable<BudgetExpenseEntry> transactions, {
  required DateTime now,
}) {
  final localNow = now.toLocal();
  final monthStart = DateTime(localNow.year, localNow.month);
  final nextMonthStart = DateTime(localNow.year, localNow.month + 1);
  final expensesByCategory = <String, double>{};

  for (final transaction in transactions) {
    if (!transaction.isExpense) continue;

    final localDate = transaction.date.toLocal();
    if (localDate.isBefore(monthStart) || !localDate.isBefore(nextMonthStart)) {
      continue;
    }

    final category = transaction.category ?? 'Dépense';
    expensesByCategory[category] =
        (expensesByCategory[category] ?? 0) + transaction.amount;
  }

  return expensesByCategory;
}
