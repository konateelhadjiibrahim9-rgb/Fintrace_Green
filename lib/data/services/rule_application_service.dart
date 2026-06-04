import '../models/transaction_model.dart';
import '../models/transaction_rule_model.dart';
import '../repositories/firebase_transaction_rule_repository.dart';
import '../repositories/firebase_transaction_repository.dart';
import '../../core/utils/app_logger.dart';

/// Service pour appliquer automatiquement les règles aux transactions
class RuleApplicationService {
  final FirebaseTransactionRuleRepository _ruleRepository;
  final FirebaseTransactionRepository _transactionRepository;

  RuleApplicationService(this._ruleRepository, this._transactionRepository);

  /// Appliquer les règles à une nouvelle transaction et retourner la transaction modifiée
  Future<TransactionModel> applyRules(
    String userId,
    TransactionModel transaction,
  ) async {
    try {
      AppLogger.info(
        'Application des règles pour transaction: ${transaction.id}',
      );

      // Récupérer toutes les règles actives
      final rules = await _ruleRepository.getActiveRules(userId);
      if (rules.isEmpty) {
        return transaction;
      }

      // Trier par priorité
      rules.sort((a, b) => b.priority.compareTo(a.priority));

      var modifiedTransaction = transaction;

      // Appliquer chaque règle dans l'ordre
      for (final rule in rules) {
        // Vérifier si la règle correspond
        if (rule.matches(
          transaction.title,
          transaction.description,
          transaction.amount,
          transaction.type.name.toUpperCase(),
        )) {
          AppLogger.info(
            'Règle "${rule.name}" s\'applique à la transaction ${transaction.id}',
          );

          // Appliquer l'action appropriée
          switch (rule.action) {
            case RuleAction.autoCategorize:
              if (rule.targetCategory != null) {
                modifiedTransaction = modifiedTransaction.copyWith(
                  category: rule.targetCategory,
                );
                AppLogger.info(
                  'Catégorie auto-assignée: ${rule.targetCategory}',
                );
              }

            case RuleAction.autoTag:
              // Tags feature - just log for now
              AppLogger.info('Tags à appliquer: ${rule.targetTags}');

            case RuleAction.autoApprove:
              // Marquer comme approuvée
              AppLogger.info('Transaction auto-approuvée par règle');

            case RuleAction.highlight:
              // Application côté UI, enregistrer seulement
              AppLogger.info('Transaction marquée pour surbrillance');

            case RuleAction.notify:
              // À implémenter avec système de notifications
              AppLogger.info('Notification à déclencher pour cette règle');
          }

          // Incrémenter le compteur d'exécution
          await _ruleRepository.incrementExecutionCount(userId, rule.id);
        }
      }

      return modifiedTransaction;
    } catch (e) {
      AppLogger.error('Erreur application des règles', e, StackTrace.current);
      return transaction;
    }
  }

  /// Appliquer les règles à toutes les transactions d'un utilisateur
  Future<int> applyRulesToAllTransactions(String userId) async {
    try {
      AppLogger.info('Début: application des règles à toutes les transactions');

      final rules = await _ruleRepository.getActiveRules(userId);
      if (rules.isEmpty) {
        AppLogger.info('Aucune règle active pour appliquer');
        return 0;
      }

      final transactions = await _transactionRepository.getTransactions(
        userId: userId,
      );

      int appliedCount = 0;

      for (final transaction in transactions) {
        final modifiedTransaction = await applyRules(userId, transaction);

        // Si la transaction a été modifiée, la mettre à jour
        if (modifiedTransaction.category != transaction.category) {
          await _transactionRepository.updateTransaction(
            userId: userId,
            transactionId: transaction.id,
            accountId: transaction.accountId ?? '',
            toAccountId: transaction.toAccountId,
            title: modifiedTransaction.title,
            description: modifiedTransaction.description,
            amount: modifiedTransaction.amount,
            type: modifiedTransaction.type,
            category: modifiedTransaction.category,
            source: modifiedTransaction.source,
            date: modifiedTransaction.date.toDate(),
          );
          appliedCount++;
        }
      }

      AppLogger.info('Règles appliquées à $appliedCount transactions');
      return appliedCount;
    } catch (e) {
      AppLogger.error(
        'Erreur application règles en masse',
        e,
        StackTrace.current,
      );
      return 0;
    }
  }

  /// Vérifier les règles qui s'appliqueraient à une nouvelle transaction (pré-visualisation)
  Future<List<TransactionRuleModel>> previewApplicableRules(
    String userId,
    String title,
    String description,
    double amount,
    String transactionType,
  ) async {
    try {
      final rules = await _ruleRepository.getActiveRules(userId);

      // Filtrer les règles qui correspondent
      final applicableRules = rules
          .where(
            (rule) => rule.matches(title, description, amount, transactionType),
          )
          .toList();

      return applicableRules;
    } catch (e) {
      AppLogger.error('Erreur pré-visualisation règles', e, StackTrace.current);
      return [];
    }
  }

  /// Obtenir les statistiques de chaque règle
  Future<Map<String, int>> getRuleStatistics(String userId) async {
    try {
      final rules = await _ruleRepository.getAllRules(userId);
      final statistics = <String, int>{};

      for (final rule in rules) {
        statistics[rule.id] = rule.executionCount ?? 0;
      }

      return statistics;
    } catch (e) {
      AppLogger.error('Erreur statistiques règles', e, StackTrace.current);
      return {};
    }
  }
}
