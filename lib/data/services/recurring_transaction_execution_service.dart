import '../models/transaction_model.dart';
import '../repositories/firebase_transaction_repository.dart';
import '../repositories/account_repository.dart';
import '../repositories/recurring_transaction_repository.dart';
import '../../core/utils/app_logger.dart';

/// Service pour gérer l'auto-création des transactions récurrentes
class RecurringTransactionExecutionService {
  final FirebaseTransactionRepository _transactionRepository =
      FirebaseTransactionRepository();
  final AccountRepository _accountRepository = AccountRepository();
  final RecurringTransactionRepository _recurringRepository =
      RecurringTransactionRepository();

  /// Exécuter les transactions récurrentes dues pour un utilisateur
  Future<List<TransactionModel>> executeRecurringTransactions({
    required String userId,
  }) async {
    try {
      AppLogger.info('🔄 Exécution des transactions récurrentes pour $userId');

      final defaultAccount = await _accountRepository.getDefaultAccount(userId);
      if (defaultAccount == null) {
        AppLogger.info(
          '⚠️ Aucun compte par défaut: exécution transactions récurrentes ignorée',
        );
        return [];
      }

      // Récupérer tous les modèles récurrents actifs
      final createdTransactions = <TransactionModel>[];
      final now = DateTime.now();

      final recurringTransactions = await _recurringRepository
          .getActiveByUserId(userId);

      for (final recurring in recurringTransactions) {
        // Vérifier si elle doit s'exécuter
        if (!recurring.shouldExecuteToday()) {
          continue;
        }

        try {
          // Créer la transaction
          final transaction = await _transactionRepository.createTransaction(
            userId: userId,
            accountId: defaultAccount.id,
            title: recurring.title,
            description: recurring.description,
            amount: recurring.amount,
            type: recurring.type,
            category: recurring.category,
            source: recurring.source,
            date: now,
          );

          createdTransactions.add(transaction);

          // Mettre à jour le modèle récurrent
          int? newRemainingCount = recurring.remainingCount;
          if (newRemainingCount != null && newRemainingCount > 0) {
            newRemainingCount--;
          }

          await _recurringRepository.markExecuted(
            userId,
            recurring.id,
            newRemainingCount,
          );

          AppLogger.info('✅ Transaction récurrente créée: ${recurring.title}');
        } catch (e) {
          AppLogger.error(
            '❌ Erreur création transaction récurrente ${recurring.title}',
            e,
          );
        }
      }

      AppLogger.info(
        '✅ ${createdTransactions.length} transactions récurrentes créées',
      );
      return createdTransactions;
    } catch (e) {
      AppLogger.error('❌ Erreur exécution transactions récurrentes', e);
      rethrow;
    }
  }
}
