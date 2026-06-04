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

  Future<void> addToGoal(String userId, String goalId, double amount) async {
    try {
      await _repository.addToGoal(userId, goalId, amount);
      if (state.hasValue) {
        final list = state.value!;
        final index = list.indexWhere((g) => g.id == goalId);
        if (index >= 0) {
          final goal = list[index];
          list[index] = goal.copyWith(
            currentAmount: goal.currentAmount + amount,
            updatedAt: DateTime.now(),
          );
          state = AsyncValue.data([...list]);
        }
      }
    } catch (e) {
      rethrow;
    }
  }
}

final savingsGoalNotifierProvider =
    StateNotifierProvider<
      SavingsGoalNotifier,
      AsyncValue<List<SavingsGoalModel>>
    >((ref) {
      return SavingsGoalNotifier(ref.watch(savingsGoalRepositoryProvider));
    });
