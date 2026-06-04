import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/recurring_transaction_model.dart';
import '../models/transaction_model.dart';
import '../repositories/firebase_transaction_repository.dart';
import '../repositories/account_repository.dart';
import '../../core/utils/app_logger.dart';

/// Service pour gérer l'auto-création des transactions récurrentes
class RecurringTransactionExecutionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseTransactionRepository _transactionRepository =
      FirebaseTransactionRepository();
  final AccountRepository _accountRepository = AccountRepository();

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
      final recurringRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('recurringTransactions');

      final snapshot = await recurringRef
          .where('isEnabled', isEqualTo: true)
          .get();

      final createdTransactions = <TransactionModel>[];
      final now = DateTime.now();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final recurring = RecurringTransactionModel.fromJson(data, doc.id);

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

          await recurringRef.doc(doc.id).update({
            'lastExecutedAt': FieldValue.serverTimestamp(),
            'remainingCount': newRemainingCount,
          });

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

  /// Vérifier et exécuter les transactions récurrentes pour tous les utilisateurs
  /// À appeler via Cloud Function ou service de tâche planifiée
  Future<void> checkAndExecuteAllRecurringTransactions() async {
    try {
      AppLogger.info('🔍 Vérification de toutes les transactions récurrentes');

      final usersRef = _firestore.collection('users');
      final usersSnapshot = await usersRef.get();

      int totalCreated = 0;
      for (var userDoc in usersSnapshot.docs) {
        final userId = userDoc.id;
        try {
          final created = await executeRecurringTransactions(userId: userId);
          totalCreated += created.length;
        } catch (e) {
          AppLogger.error('Erreur pour utilisateur $userId', e);
        }
      }

      AppLogger.info(
        '✅ Total de $totalCreated transactions récurrentes créées',
      );
    } catch (e) {
      AppLogger.error('❌ Erreur vérification globale', e);
      rethrow;
    }
  }
}
