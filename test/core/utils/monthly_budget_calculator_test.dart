import 'package:fin_trace/core/utils/monthly_budget_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('calculateCurrentMonthExpensesByCategory', () {
    final now = DateTime(2026, 6, 15, 12);

    test('counts current-month expenses and excludes prior/next months', () {
      final monthStart = DateTime(now.year, now.month);
      final nextMonthStart = DateTime(now.year, now.month + 1);

      final totals = calculateCurrentMonthExpensesByCategory([
        BudgetExpenseEntry(
          date: monthStart,
          category: 'Nourriture',
          amount: 1000,
          isExpense: true,
        ),
        BudgetExpenseEntry(
          date: DateTime(2026, 6, 10),
          category: 'Nourriture',
          amount: 2500,
          isExpense: true,
        ),
        BudgetExpenseEntry(
          date: monthStart.subtract(const Duration(microseconds: 1)),
          category: 'Nourriture',
          amount: 9000,
          isExpense: true,
        ),
        BudgetExpenseEntry(
          date: nextMonthStart,
          category: 'Nourriture',
          amount: 8000,
          isExpense: true,
        ),
        BudgetExpenseEntry(
          date: DateTime(2026, 6, 12),
          category: 'Salaire',
          amount: 50000,
          isExpense: false,
        ),
      ], now: now);

      expect(totals, {'Nourriture': 3500});
    });

    test('uses local calendar dates for UTC transaction instants', () {
      final monthStart = DateTime(now.year, now.month);
      final justBeforeLocalMonth = monthStart.toUtc().subtract(
        const Duration(minutes: 1),
      );
      final justInsideLocalMonth = monthStart.toUtc().add(
        const Duration(minutes: 1),
      );

      final totals = calculateCurrentMonthExpensesByCategory([
        BudgetExpenseEntry(
          date: justBeforeLocalMonth,
          category: 'Courses',
          amount: 1200,
          isExpense: true,
        ),
        BudgetExpenseEntry(
          date: justInsideLocalMonth,
          category: 'Courses',
          amount: 800,
          isExpense: true,
        ),
      ], now: now);

      expect(totals, {'Courses': 800});
    });
  });
}
