import 'package:fin_trace/data/models/budget_model.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingUnifiedTransactionService extends UnifiedTransactionService {
  _FailingUnifiedTransactionService(super.ref);

  @override
  Future<List<UnifiedTransaction>> getAllTransactions(String userId) async {
    throw StateError('Mobile Money transaction load failed');
  }
}

void main() {
  test('transaction load errors are exposed by budget progress', () async {
    final now = DateTime.now();
    final budget = BudgetModel(
      id: 'budget-1',
      userId: 'user-1',
      category: 'Nourriture',
      limitAmount: 10000,
      createdAt: now,
      updatedAt: now,
    );
    final container = ProviderContainer(
      overrides: [
        budgetsProvider.overrideWith((ref, userId) async => [budget]),
        unifiedTransactionServiceProvider.overrideWith(
          (ref) => _FailingUnifiedTransactionService(ref),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(budgetsWithProgressProvider(BudgetProgressQuery(userId: 'user-1', period: BudgetPeriod.currentMonth(now))).future),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'Mobile Money transaction load failed',
        ),
      ),
    );
  });
}
