import 'package:fin_trace/data/models/recurring_transaction_model.dart';
import 'package:fin_trace/data/repositories/recurring_transaction_repository.dart';
import 'package:fin_trace/presentation/providers/firebase_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

final recurringTransactionRepositoryProvider =
    Provider<RecurringTransactionRepository>((ref) {
      return RecurringTransactionRepository();
    });

// Stream de toutes les transactions récurrentes de l'utilisateur connecté
final recurringTransactionsProvider =
    StreamProvider<List<RecurringTransactionModel>>((ref) {
      final user = ref.watch(currentUserProvider);
      final repository = ref.watch(recurringTransactionRepositoryProvider);

      if (user == null) {
        return Stream.empty();
      }
      return repository.streamByUserId(user.uid);
    });

// Transactions récurrentes actives uniquement
final activeRecurringTransactionsProvider =
    FutureProvider<List<RecurringTransactionModel>>((ref) async {
      final user = ref.watch(currentUserProvider);
      final repository = ref.watch(recurringTransactionRepositoryProvider);

      if (user == null) {
        return [];
      }
      return repository.getActiveByUserId(user.uid);
    });

// Notifier pour CRUD operations
class RecurringTransactionNotifier extends StateNotifier<AsyncValue<void>> {
  final RecurringTransactionRepository _repository;
  final String userId;
  final Ref ref;

  RecurringTransactionNotifier({
    required RecurringTransactionRepository repository,
    required this.userId,
    required this.ref,
  }) : _repository = repository,
       super(const AsyncValue.data(null));

  Future<void> createRecurringTransaction(
    RecurringTransactionModel transaction,
  ) async {
    state = const AsyncValue.loading();
    try {
      await _repository.create(transaction);
      state = const AsyncValue.data(null);
      AppLogger.info('✅ Transaction récurrente créée: ${transaction.title}');
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      AppLogger.error('❌ Erreur création transaction récurrente', e, st);
    }
  }

  Future<void> updateRecurringTransaction(
    RecurringTransactionModel transaction,
  ) async {
    state = const AsyncValue.loading();
    try {
      await _repository.update(transaction);
      state = const AsyncValue.data(null);
      AppLogger.info(
        '✅ Transaction récurrente mise à jour: ${transaction.title}',
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      AppLogger.error('❌ Erreur mise à jour transaction récurrente', e, st);
    }
  }

  Future<void> deleteRecurringTransaction(String id) async {
    state = const AsyncValue.loading();
    try {
      await _repository.delete(userId, id);
      state = const AsyncValue.data(null);
      AppLogger.info('✅ Transaction récurrente supprimée: $id');
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      AppLogger.error('❌ Erreur suppression transaction récurrente', e, st);
    }
  }
}

// Provider du notifier
final recurringTransactionNotifierProvider =
    StateNotifierProvider.family<
      RecurringTransactionNotifier,
      AsyncValue<void>,
      String
    >((ref, userId) {
      final repository = ref.watch(recurringTransactionRepositoryProvider);
      return RecurringTransactionNotifier(
        repository: repository,
        userId: userId,
        ref: ref,
      );
    });
