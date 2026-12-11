import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';

void main() {
  group('BudgetPeriod', () {
    test('includes only dates in the selected local calendar month', () {
      const period = BudgetPeriod(2026, 12);
      expect(period.contains(DateTime(2026, 11, 30, 23, 59, 59)), isFalse);
      expect(period.contains(DateTime(2026, 12, 1)), isTrue);
      expect(period.contains(DateTime(2026, 12, 31, 23, 59, 59)), isTrue);
      expect(period.contains(DateTime(2027, 1, 1)), isFalse);
    });

    test(
      'uses local month after converting UTC instants across boundaries',
      () {
        final utcAtLocalMonthStart = DateTime.utc(2026, 12, 1);
        final local = utcAtLocalMonthStart.toLocal();
        final period = BudgetPeriod(local.year, local.month);
        expect(period.contains(utcAtLocalMonthStart), isTrue);
        expect(
          BudgetPeriod(
            local.year,
            local.month == 1 ? 12 : local.month - 1,
          ).contains(utcAtLocalMonthStart),
          isFalse,
        );
      },
    );

    test('current period is captured from the supplied date', () {
      final period = BudgetPeriod.current(DateTime(2024, 2, 29));
      expect(period.year, 2024);
      expect(period.month, 2);
    });
  });
}
