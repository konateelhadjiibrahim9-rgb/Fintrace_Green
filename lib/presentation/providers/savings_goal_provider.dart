import 'package:fin_trace/data/models/savings_goal_model.dart';
import 'package:fin_trace/data/repositories/savings_goal_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final savingsGoalRepositoryProvider = Provider<SavingsGoalRepository>((ref) {
  return SavingsGoalRepository();
});

final savingsGoalsProvider =
    StreamProvider.family<List<SavingsGoalModel>, String>((ref, userId) {
      final repository = ref.watch(savingsGoalRepositoryProvider);
      return repository.streamByUserId(userId);
    });

final activeSavingsGoalsProvider =
    FutureProvider.family<List<SavingsGoalModel>, String>((ref, userId) {
      final repository = ref.watch(savingsGoalRepositoryProvider);
      return repository.getActiveByUserId(userId);
    });

class SavingsGoalNotifier
    extends StateNotifier<AsyncValue<List<SavingsGoalModel>>> {
  final SavingsGoalRepository _repository;

  SavingsGoalNotifier(this._repository) : super(const AsyncValue.loading());

  Future<void> loadGoals(String userId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getByUserId(userId));
  }

  Future<void> create(SavingsGoalModel goal) async {
    final previous = state;
    try {
      final created = await _repository.create(goal);
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!, created]);
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> update(SavingsGoalModel goal) async {
    final previous = state;
    try {
      final updated = await _repository.update(goal);
      if (state.hasValue) {
        final list = state.value!;
        final index = list.indexWhere((g) => g.id == goal.id);
        if (index >= 0) {
          list[index] = updated;
          state = AsyncValue.data([...list]);
        }
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> delete(String userId, String goalId) async {
    final previous = state;
    try {
      await _repository.delete(userId, goalId);
      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((g) => g.id != goalId).toList(),
        );
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> contribute({
    required String userId,
    required String goalId,
    required String sourceAccountId,
    required SavingsGoalSourceAccountType sourceType,
    required double amount,
    required String contributionId,
  }) async {
    final updated = await _repository.contribute(
      userId: userId,
      goalId: goalId,
      sourceAccountId: sourceAccountId,
      sourceType: sourceType,
      amount: amount,
      contributionId: contributionId,
    );
    _replace(updated);
  }

  Future<void> updateContribution({
    required String userId,
    required String contributionId,
    required SavingsGoalSourceAccountType sourceType,
    required double newAmount,
  }) async {
    final updated = await _repository.updateContribution(
      userId: userId,
      contributionId: contributionId,
      sourceType: sourceType,
      newAmount: newAmount,
    );
    _replace(updated);
  }

  Future<void> deleteContribution({
    required String userId,
    required String contributionId,
    required SavingsGoalSourceAccountType sourceType,
  }) async {
    final updated = await _repository.deleteContribution(
      userId: userId,
      contributionId: contributionId,
      sourceType: sourceType,
    );
    _replace(updated);
  }

  void _replace(SavingsGoalModel updated) {
    if (!state.hasValue) return;
    final list = state.value!;
    final index = list.indexWhere((goal) => goal.id == updated.id);
    if (index < 0) return;
    final next = [...list]..[index] = updated;
    state = AsyncValue.data(next);
  }
}

final savingsGoalNotifierProvider =
    StateNotifierProvider<
      SavingsGoalNotifier,
      AsyncValue<List<SavingsGoalModel>>
    >((ref) {
      return SavingsGoalNotifier(ref.watch(savingsGoalRepositoryProvider));
    });
