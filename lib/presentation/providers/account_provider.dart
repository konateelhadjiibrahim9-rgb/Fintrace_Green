import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/repositories/account_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'unified_transaction_provider.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository();
});

final accountsProvider = StreamProvider.family<List<AccountModel>, String>((
  ref,
  userId,
) {
  final repository = ref.watch(accountRepositoryProvider);
  return repository.streamAccountsByUserId(userId);
});

final defaultAccountProvider = FutureProvider.family<AccountModel?, String>((
  ref,
  userId,
) {
  final repository = ref.watch(accountRepositoryProvider);
  return repository.getDefaultAccount(userId);
});

final accountByIdProvider =
    FutureProvider.family<AccountModel?, (String, String)>((ref, params) {
      final (userId, accountId) = params;
      final repository = ref.watch(accountRepositoryProvider);
      return repository.getAccountById(userId, accountId);
    });

class AccountNotifier extends StateNotifier<AsyncValue<List<AccountModel>>> {
  final AccountRepository _repository;
  final Ref _ref;

  AccountNotifier(this._repository, this._ref)
    : super(const AsyncValue.loading());

  Future<void> loadAccounts(String userId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repository.getAccountsByUserId(userId),
    );
  }

  Future<void> createAccount(AccountModel account) async {
    final previous = state;
    try {
      final created = await _repository.createAccount(account);
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!, created]);
      }
      // Invalider le provider de solde total pour forcer le recalcul
      _ref.invalidate(unifiedTotalBalanceProvider);
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> updateAccount(AccountModel account) async {
    final previous = state;
    try {
      final updated = await _repository.updateAccount(account);
      if (state.hasValue) {
        final list = state.value!;
        final index = list.indexWhere((a) => a.id == account.id);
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

  Future<void> deleteAccount(String userId, String accountId) async {
    final previous = state;
    try {
      await _repository.deleteAccount(userId, accountId);
      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((a) => a.id != accountId).toList(),
        );
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> setDefaultAccount(String userId, String accountId) async {
    try {
      await _repository.setDefaultAccount(userId, accountId);
      await loadAccounts(userId);
    } catch (e) {
      rethrow;
    }
  }
}

final accountNotifierProvider =
    StateNotifierProvider<AccountNotifier, AsyncValue<List<AccountModel>>>(
      (ref) => AccountNotifier(ref.watch(accountRepositoryProvider), ref),
    );
