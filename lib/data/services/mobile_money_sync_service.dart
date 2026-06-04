import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/repositories/mobile_money_account_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_transaction_repository.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';
import 'package:fin_trace/data/services/mobile_money_api_service.dart';
import 'package:fin_trace/data/services/auto_category_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class MobileMoneySyncService {
  final MobileMoneyApiService _apiService = MobileMoneyApiService();
  final MobileMoneyAccountRepository _accountRepo =
      MobileMoneyAccountRepository();
  final MobileMoneyTransactionRepository _mmTransactionRepo =
      MobileMoneyTransactionRepository();
  final FirebaseTransactionRepository _transactionRepo =
      FirebaseTransactionRepository();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<bool> syncAccount(MobileMoneyAccount account) async {
    try {
      AppLogger.info('Début sync compte ${account.provider.displayName}');

      final token = await _getStoredToken(account.id);
      if (token == null) {
        AppLogger.warning('Token non trouvé pour compte ${account.id}');
        await _accountRepo.updateSyncStatus(
          userId: account.userId,
          accountId: account.id,
          lastSyncError: 'Token manquant - reconnexion requise',
        );
        return false;
      }

      final startDate =
          account.lastSyncDate ??
          DateTime.now().subtract(const Duration(days: 30));
      final endDate = DateTime.now();

      final rawTransactions = await _apiService.fetchTransactions(
        provider: account.provider,
        token: token,
        phoneNumber: account.phoneNumber,
        startDate: startDate,
        endDate: endDate,
      );

      if (rawTransactions.isEmpty) {
        AppLogger.info('Aucune nouvelle transaction pour ${account.id}');
        await _accountRepo.updateSyncStatus(
          userId: account.userId,
          accountId: account.id,
          lastSyncDate: DateTime.now(),
        );
        return true;
      }

      int importedCount = 0;
      for (final rawTx in rawTransactions) {
        final existing = await _mmTransactionRepo.getTransactionByExternalId(
          account.userId,
          rawTx['id'] as String,
        );

        if (existing == null) {
          final mmTransaction = _parseTransaction(rawTx, account);
          await _mmTransactionRepo.createTransaction(mmTransaction);
          importedCount++;
        }
      }

      await _accountRepo.updateSyncStatus(
        userId: account.userId,
        accountId: account.id,
        lastSyncDate: DateTime.now(),
      );

      AppLogger.info('Sync terminé: $importedCount nouvelles transactions');
      return true;
    } catch (e, st) {
      AppLogger.error('Erreur sync compte Mobile Money', e, st);
      await _accountRepo.updateSyncStatus(
        userId: account.userId,
        accountId: account.id,
        lastSyncError: e.toString(),
      );
      return false;
    }
  }

  Future<void> syncAllAccounts(String userId) async {
    try {
      final accounts = await _accountRepo.getAccounts(userId);
      final activeAccounts = accounts.where((a) => a.isActive).toList();

      AppLogger.info('Sync de ${activeAccounts.length} comptes Mobile Money');

      for (final account in activeAccounts) {
        await syncAccount(account);
      }

      AppLogger.info('Sync de tous les comptes terminée');
    } catch (e, st) {
      AppLogger.error('Erreur sync tous les comptes', e, st);
    }
  }

  Future<TransactionModel?> importMobileMoneyTransaction({
    required MobileMoneyTransaction mmTransaction,
    required String accountId,
  }) async {
    try {
      if (mmTransaction.imported) {
        AppLogger.warning('Transaction déjà importée: ${mmTransaction.id}');
        return null;
      }

      final transactionType = _convertToTransactionType(mmTransaction.type);
      final category = AutoCategoryService.suggestCategory(
        mmTransaction.description,
      );

      final createdTransaction = await _transactionRepo.createTransaction(
        userId: mmTransaction.userId,
        accountId: accountId,
        toAccountId: null,
        title: _generateTitle(mmTransaction),
        description: mmTransaction.description,
        amount: mmTransaction.amount,
        type: transactionType,
        category: category,
        source: 'Mobile Money - ${mmTransaction.provider.displayName}',
        date: mmTransaction.transactionDate,
      );

      await _mmTransactionRepo.markAsImported(
        mmTransaction.userId,
        mmTransaction.id,
        createdTransaction.id,
      );

      AppLogger.info(
        'Transaction Mobile Money importée: ${createdTransaction.id}',
      );
      return createdTransaction;
    } catch (e, st) {
      AppLogger.error('Erreur import transaction Mobile Money', e, st);
      return null;
    }
  }

  Future<int> importAllPendingTransactions({
    required String userId,
    required String accountId,
  }) async {
    try {
      final pendingTransactions = await _mmTransactionRepo.getTransactions(
        userId: userId,
        imported: false,
        limit: 500,
      );

      int importedCount = 0;
      for (final mmTx in pendingTransactions) {
        final imported = await importMobileMoneyTransaction(
          mmTransaction: mmTx,
          accountId: accountId,
        );
        if (imported != null) {
          importedCount++;
        }
      }

      AppLogger.info('$importedCount transactions importées');
      return importedCount;
    } catch (e, st) {
      AppLogger.error('Erreur import transactions en masse', e, st);
      return 0;
    }
  }

  Future<void> storeToken(String accountId, String token) async {
    try {
      await _secureStorage.write(key: 'mm_token_$accountId', value: token);
      AppLogger.info('Token stocké pour compte $accountId');
    } catch (e, st) {
      AppLogger.error('Erreur stockage token', e, st);
    }
  }

  Future<String?> _getStoredToken(String accountId) async {
    try {
      return await _secureStorage.read(key: 'mm_token_$accountId');
    } catch (e, st) {
      AppLogger.error('Erreur lecture token', e, st);
      return null;
    }
  }

  Future<void> deleteToken(String accountId) async {
    try {
      await _secureStorage.delete(key: 'mm_token_$accountId');
      AppLogger.info('Token supprimé pour compte $accountId');
    } catch (e, st) {
      AppLogger.error('Erreur suppression token', e, st);
    }
  }

  MobileMoneyTransaction _parseTransaction(
    Map<String, dynamic> data,
    MobileMoneyAccount account,
  ) {
    return MobileMoneyTransaction(
      id: '',
      userId: account.userId,
      mobileMoneyAccountId: account.id,
      provider: account.provider,
      externalId: data['id'] as String,
      type: _parseTransactionType(data['type'] as String),
      status: _parseTransactionStatus(data['status'] as String),
      amount: (data['amount'] as num).toDouble(),
      currency: data['currency'] as String? ?? 'XOF',
      description: data['description'] as String? ?? '',
      counterparty: data['counterparty'] as String?,
      transactionDate: DateTime.parse(data['date'] as String),
      imported: false,
      rawData: data,
      createdAt: DateTime.now(),
    );
  }

  MobileMoneyTransactionType _parseTransactionType(String type) {
    switch (type.toLowerCase()) {
      case 'deposit':
      case 'credit':
        return MobileMoneyTransactionType.deposit;
      case 'withdrawal':
      case 'debit':
        return MobileMoneyTransactionType.withdrawal;
      case 'transfer':
        return MobileMoneyTransactionType.transfer;
      case 'payment':
        return MobileMoneyTransactionType.payment;
      case 'refund':
        return MobileMoneyTransactionType.refund;
      case 'fee':
        return MobileMoneyTransactionType.fee;
      default:
        return MobileMoneyTransactionType.payment;
    }
  }

  MobileMoneyTransactionStatus _parseTransactionStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return MobileMoneyTransactionStatus.pending;
      case 'completed':
      case 'success':
        return MobileMoneyTransactionStatus.completed;
      case 'failed':
      case 'error':
        return MobileMoneyTransactionStatus.failed;
      case 'cancelled':
        return MobileMoneyTransactionStatus.cancelled;
      default:
        return MobileMoneyTransactionStatus.completed;
    }
  }

  TransactionType _convertToTransactionType(MobileMoneyTransactionType type) {
    switch (type) {
      case MobileMoneyTransactionType.deposit:
      case MobileMoneyTransactionType.refund:
        return TransactionType.income;
      case MobileMoneyTransactionType.withdrawal:
      case MobileMoneyTransactionType.payment:
      case MobileMoneyTransactionType.fee:
        return TransactionType.expense;
      case MobileMoneyTransactionType.transfer:
        return TransactionType.transfer;
    }
  }

  String _generateTitle(MobileMoneyTransaction transaction) {
    switch (transaction.type) {
      case MobileMoneyTransactionType.deposit:
        return 'Dépôt ${transaction.provider.displayName}';
      case MobileMoneyTransactionType.withdrawal:
        return 'Retrait ${transaction.provider.displayName}';
      case MobileMoneyTransactionType.transfer:
        return 'Transfert ${transaction.provider.displayName}';
      case MobileMoneyTransactionType.payment:
        return 'Paiement ${transaction.provider.displayName}';
      case MobileMoneyTransactionType.refund:
        return 'Remboursement ${transaction.provider.displayName}';
      case MobileMoneyTransactionType.fee:
        return 'Frais ${transaction.provider.displayName}';
    }
  }
}
