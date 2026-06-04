import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/data/repositories/mobile_money_account_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_transaction_repository.dart';
import 'package:fin_trace/data/services/mobile_money_sync_service.dart';
import 'package:fin_trace/data/services/mobile_money_api_service.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';

final mobileMoneyAccountRepositoryProvider = Provider((ref) {
  return MobileMoneyAccountRepository();
});

final mobileMoneyTransactionRepositoryProvider = Provider((ref) {
  return MobileMoneyTransactionRepository();
});

final mobileMoneyApiServiceProvider = Provider((ref) {
  return MobileMoneyApiService();
});

final mobileMoneySyncServiceProvider = Provider((ref) {
  return MobileMoneySyncService();
});

final mobileMoneyAccountsProvider =
    StreamProvider.family<List<MobileMoneyAccount>, String>((ref, userId) {
      final repository = ref.watch(mobileMoneyAccountRepositoryProvider);
      return repository.watchAccounts(userId);
    });

final mobileMoneyTransactionsProvider =
    StreamProvider.family<
      List<MobileMoneyTransaction>,
      ({String userId, String? accountId, bool? imported})
    >((ref, params) {
      final repository = ref.watch(mobileMoneyTransactionRepositoryProvider);
      return repository.watchTransactions(
        userId: params.userId,
        mobileMoneyAccountId: params.accountId,
        imported: params.imported,
      );
    });

final unimportedTransactionsCountProvider = FutureProvider.family<int, String>((
  ref,
  userId,
) async {
  final repository = ref.watch(mobileMoneyTransactionRepositoryProvider);
  return await repository.getUnimportedCount(userId);
});

class MobileMoneyNotifier extends StateNotifier<AsyncValue<void>> {
  MobileMoneyNotifier(this.ref) : super(const AsyncValue.data(null));

  final Ref ref;

  Future<MobileMoneyAccount?> connectAccount({
    required String userId,
    required MobileMoneyAccount account,
    required double initialBalance,
  }) async {
    state = const AsyncValue.loading();

    try {
      final repository = ref.read(mobileMoneyAccountRepositoryProvider);

      // Créer le compte avec le solde initial
      final accountWithBalance = account.copyWith(
        currentBalance: initialBalance,
      );

      final createdAccount = await repository.createAccount(accountWithBalance);

      // Créer une transaction "Solde initial" pour le compte
      if (initialBalance > 0) {
        final transactionRepository = ref.read(
          mobileMoneyTransactionRepositoryProvider,
        );
        final now = DateTime.now();

        final initialTransaction = MobileMoneyTransaction(
          id: '',
          userId: userId,
          mobileMoneyAccountId: createdAccount.id,
          provider: createdAccount.provider,
          externalId: 'INITIAL_${createdAccount.id}',
          type: MobileMoneyTransactionType.deposit,
          status: MobileMoneyTransactionStatus.completed,
          amount: initialBalance,
          currency: createdAccount.currency,
          description: 'Solde initial',
          counterparty: 'Création du compte',
          transactionDate: now,
          imported: false,
          createdAt: now,
        );

        await transactionRepository.createTransaction(initialTransaction);
        AppLogger.info(
          '✅ Transaction solde initial créée: $initialBalance FCFA',
        );

        // Invalider le provider des transactions MM pour forcer le refresh du stream unifié
        // Le stream unifié écoute Firestore en temps réel et se mettra à jour automatiquement
        ref.invalidate(mobileMoneyTransactionsProvider);
        AppLogger.info(
          '🔄 Provider transactions invalidé - Stream unifié va se mettre à jour',
        );
      }

      // Invalider aussi le provider des comptes pour mise à jour solde
      ref.invalidate(mobileMoneyAccountsProvider);

      // Déclencher le refresh global pour forcer recalcul solde et transactions
      ref.read(transactionRefreshProvider.notifier).refresh();
      AppLogger.info(
        '🔄 Refresh global déclenché - Solde et transactions vont se mettre à jour',
      );

      state = const AsyncValue.data(null);
      AppLogger.info(
        '✅ Compte Mobile Money créé avec solde initial: $initialBalance FCFA',
      );
      return createdAccount;
    } catch (e, st) {
      AppLogger.error('Erreur création compte Mobile Money', e, st);
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<void> disconnectAccount({
    required String userId,
    required String accountId,
  }) async {
    state = const AsyncValue.loading();

    try {
      final repository = ref.read(mobileMoneyAccountRepositoryProvider);
      final syncService = ref.read(mobileMoneySyncServiceProvider);

      await syncService.deleteToken(accountId);
      await repository.deleteAccount(userId, accountId);

      state = const AsyncValue.data(null);
      AppLogger.info('Compte Mobile Money déconnecté');
    } catch (e, st) {
      AppLogger.error('Erreur déconnexion compte Mobile Money', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> syncAccount(MobileMoneyAccount account) async {
    state = const AsyncValue.loading();

    try {
      final syncService = ref.read(mobileMoneySyncServiceProvider);
      final success = await syncService.syncAccount(account);

      state = const AsyncValue.data(null);
      return success;
    } catch (e, st) {
      AppLogger.error('Erreur sync compte', e, st);
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> syncAllAccounts(String userId) async {
    state = const AsyncValue.loading();

    try {
      final syncService = ref.read(mobileMoneySyncServiceProvider);
      await syncService.syncAllAccounts(userId);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      AppLogger.error('Erreur sync tous les comptes', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> importTransaction({
    required MobileMoneyTransaction transaction,
    required String accountId,
  }) async {
    state = const AsyncValue.loading();

    try {
      final syncService = ref.read(mobileMoneySyncServiceProvider);
      await syncService.importMobileMoneyTransaction(
        mmTransaction: transaction,
        accountId: accountId,
      );

      state = const AsyncValue.data(null);
    } catch (e, st) {
      AppLogger.error('Erreur import transaction', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  Future<int> importAllPending({
    required String userId,
    required String accountId,
  }) async {
    state = const AsyncValue.loading();

    try {
      final syncService = ref.read(mobileMoneySyncServiceProvider);
      final count = await syncService.importAllPendingTransactions(
        userId: userId,
        accountId: accountId,
      );

      state = const AsyncValue.data(null);
      return count;
    } catch (e, st) {
      AppLogger.error('Erreur import transactions en masse', e, st);
      state = AsyncValue.error(e, st);
      return 0;
    }
  }

  Future<void> toggleAccountStatus({
    required MobileMoneyAccount account,
    required bool isActive,
  }) async {
    state = const AsyncValue.loading();

    try {
      final repository = ref.read(mobileMoneyAccountRepositoryProvider);
      final updatedAccount = account.copyWith(isActive: isActive);
      await repository.updateAccount(updatedAccount);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      AppLogger.error('Erreur changement statut compte', e, st);
      state = AsyncValue.error(e, st);
    }
  }
}

final mobileMoneyNotifierProvider =
    StateNotifierProvider<MobileMoneyNotifier, AsyncValue<void>>((ref) {
      return MobileMoneyNotifier(ref);
    });
