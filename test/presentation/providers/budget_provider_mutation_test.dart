import 'package:fin_trace/data/models/budget_model.dart';
import 'package:fin_trace/data/repositories/firebase_budget_repository.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingBudgetRepository implements FirebaseBudgetRepository {
  @override
  Future<void> createBudget(BudgetModel budget) async {
    throw StateError('create failed');
  }

  @override
  Future<void> updateBudget(BudgetModel budget) async {
    throw StateError('update failed');
  }

  @override
  Future<void> deleteBudget(String userId, String budgetId) async {
    throw StateError('delete failed');
  }

  @override
  Future<List<BudgetModel>> getBudgetsByUserId(String userId) async => [];

  @override
  Future<BudgetModel?> getBudgetByCategory(
    String userId,
    String category,
  ) async => null;

  @override
  Stream<List<BudgetModel>> watchBudgetsByUserId(String userId) =>
      const Stream.empty();
}

BudgetModel _budget() {
  final now = DateTime.now();
  return BudgetModel(
    id: 'budget-1',
    userId: 'user-1',
    category: 'Nourriture',
    limitAmount: 10000,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        budgetRepositoryProvider.overrideWith(
          (ref) => _FailingBudgetRepository(),
        ),
      ],
    );
  });

  tearDown(() => container.dispose());

  test(
    'creation failure is exposed to the caller and notifier state',
    () async {
      await expectLater(
        container.read(budgetCreationProvider.notifier).createBudget(_budget()),
        throwsA(isA<StateError>()),
      );
      expect(container.read(budgetCreationProvider).hasError, isTrue);
    },
  );

  test('update failure is exposed to the caller and notifier state', () async {
    await expectLater(
      container.read(budgetCreationProvider.notifier).updateBudget(_budget()),
      throwsA(isA<StateError>()),
    );
    expect(container.read(budgetCreationProvider).hasError, isTrue);
  });

  test('delete failure is exposed to the caller and notifier state', () async {
    await expectLater(
      container
          .read(budgetCreationProvider.notifier)
          .deleteBudget('user-1', 'budget-1'),
      throwsA(isA<StateError>()),
    );
    expect(container.read(budgetCreationProvider).hasError, isTrue);
  });
}
