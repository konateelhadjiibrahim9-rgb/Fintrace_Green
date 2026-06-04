import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

/// Service pour réinitialiser la base de données Firestore d'un utilisateur
/// Supprime toutes les données associées à l'utilisateur connecté
class DatabaseResetService {
  final FirebaseFirestore _firestore;

  DatabaseResetService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Réinitialise complètement la base de données pour un utilisateur
  /// Retourne un rapport détaillé des suppressions effectuées
  Future<ResetReport> resetUserDatabase(String userId) async {
    AppLogger.info(
      '🗑️ Début de la réinitialisation de la base pour l\'utilisateur: $userId',
    );

    final report = ResetReport();

    try {
      // 1. Supprimer les comptes bancaires
      final accountsDeleted = await _deleteCollection('users/$userId/accounts');
      report.accountsDeleted = accountsDeleted;
      AppLogger.info('✅ Comptes bancaires supprimés: $accountsDeleted');

      // 2. Supprimer les comptes Mobile Money
      final mmAccountsDeleted = await _deleteCollection(
        'users/$userId/mobileMoneyAccounts',
      );
      report.mobileMoneyAccountsDeleted = mmAccountsDeleted;
      AppLogger.info('✅ Comptes Mobile Money supprimés: $mmAccountsDeleted');

      // 3. Supprimer les transactions bancaires
      final transactionsDeleted = await _deleteCollection(
        'users/$userId/transactions',
      );
      report.transactionsDeleted = transactionsDeleted;
      AppLogger.info(
        '✅ Transactions bancaires supprimées: $transactionsDeleted',
      );

      // 4. Supprimer les transactions Mobile Money
      final mmTransactionsDeleted = await _deleteCollection(
        'users/$userId/mobileMoneyTransactions',
      );
      report.mobileMoneyTransactionsDeleted = mmTransactionsDeleted;
      AppLogger.info(
        '✅ Transactions Mobile Money supprimées: $mmTransactionsDeleted',
      );

      // 5. Supprimer les objectifs d'épargne
      final savingsGoalsDeleted = await _deleteCollection(
        'users/$userId/savingsGoals',
      );
      report.savingsGoalsDeleted = savingsGoalsDeleted;
      AppLogger.info('✅ Objectifs d\'épargne supprimés: $savingsGoalsDeleted');

      // 6. Supprimer les méthodes de paiement
      final paymentMethodsDeleted = await _deleteCollection(
        'users/$userId/paymentMethods',
      );
      report.paymentMethodsDeleted = paymentMethodsDeleted;
      AppLogger.info(
        '✅ Méthodes de paiement supprimées: $paymentMethodsDeleted',
      );

      // 7. Supprimer l'historique des paiements
      final paymentHistoryDeleted = await _deleteCollection(
        'users/$userId/paymentTransactions',
      );
      report.paymentHistoryDeleted = paymentHistoryDeleted;
      AppLogger.info(
        '✅ Historique de paiements supprimé: $paymentHistoryDeleted',
      );

      // 8. Supprimer les données utilisateur (préférences, etc.)
      await _deleteUserData(userId);
      AppLogger.info('✅ Données utilisateur supprimées');

      report.success = true;
      AppLogger.info('🎯 Réinitialisation terminée avec succès');

      return report;
    } catch (e, stackTrace) {
      AppLogger.error('❌ Erreur lors de la réinitialisation', e, stackTrace);
      report.success = false;
      report.errorMessage = e.toString();
      return report;
    }
  }

  /// Supprime tous les documents d'une collection
  /// Retourne le nombre de documents supprimés
  Future<int> _deleteCollection(String collectionPath) async {
    int deletedCount = 0;

    try {
      // Récupérer les documents par lots de 500 (limite Firestore)
      final querySnapshot = await _firestore
          .collection(collectionPath)
          .limit(500)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return 0;
      }

      // Supprimer par lots pour optimiser les performances
      final batch = _firestore.batch();

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        deletedCount++;
      }

      await batch.commit();

      // S'il reste des documents, continuer la suppression
      if (querySnapshot.docs.length == 500) {
        deletedCount += await _deleteCollection(collectionPath);
      }

      return deletedCount;
    } catch (e) {
      AppLogger.error('Erreur suppression collection $collectionPath', e);
      return deletedCount;
    }
  }

  /// Supprime les données spécifiques de l'utilisateur
  Future<void> _deleteUserData(String userId) async {
    try {
      // Supprimer les préférences et autres métadonnées
      final userDoc = _firestore.collection('users').doc(userId);

      // Récupérer les champs à supprimer
      final docSnapshot = await userDoc.get();
      if (docSnapshot.exists) {
        final data = docSnapshot.data();
        if (data != null) {
          // Créer un objet vide pour les préférences utilisateur
          // mais conserver les informations de profil de base
          await userDoc.update({
            'preferences': {},
            'lastResetAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (e) {
      AppLogger.error('Erreur suppression données utilisateur', e);
    }
  }

  /// Vérifie si l'utilisateur a des données dans la base
  Future<bool> hasUserData(String userId) async {
    try {
      final collections = [
        'users/$userId/accounts',
        'users/$userId/mobileMoneyAccounts',
        'users/$userId/transactions',
        'users/$userId/mobileMoneyTransactions',
        'users/$userId/savingsGoals',
      ];

      for (final collectionPath in collections) {
        final snapshot = await _firestore
            .collection(collectionPath)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) {
          return true;
        }
      }

      return false;
    } catch (e) {
      AppLogger.error('Erreur vérification données utilisateur', e);
      return false;
    }
  }
}

/// Rapport détaillé de la réinitialisation
class ResetReport {
  bool success = false;
  String? errorMessage;
  int accountsDeleted = 0;
  int mobileMoneyAccountsDeleted = 0;
  int transactionsDeleted = 0;
  int mobileMoneyTransactionsDeleted = 0;
  int savingsGoalsDeleted = 0;
  int paymentMethodsDeleted = 0;
  int paymentHistoryDeleted = 0;

  int get totalDeleted =>
      accountsDeleted +
      mobileMoneyAccountsDeleted +
      transactionsDeleted +
      mobileMoneyTransactionsDeleted +
      savingsGoalsDeleted +
      paymentMethodsDeleted +
      paymentHistoryDeleted;

  String get summary {
    if (!success) {
      return 'Échec de la réinitialisation: $errorMessage';
    }

    final items = <String>[];
    if (accountsDeleted > 0)
      items.add('$accountsDeleted compte(s) bancaire(s)');
    if (mobileMoneyAccountsDeleted > 0)
      items.add('$mobileMoneyAccountsDeleted compte(s) Mobile Money');
    if (transactionsDeleted > 0)
      items.add('$transactionsDeleted transaction(s) bancaire(s)');
    if (mobileMoneyTransactionsDeleted > 0)
      items.add('$mobileMoneyTransactionsDeleted transaction(s) Mobile Money');
    if (savingsGoalsDeleted > 0)
      items.add('$savingsGoalsDeleted objectif(s) d\'épargne');
    if (paymentMethodsDeleted > 0)
      items.add('$paymentMethodsDeleted méthode(s) de paiement');
    if (paymentHistoryDeleted > 0)
      items.add('$paymentHistoryDeleted historique(s) de paiement');

    if (items.isEmpty) {
      return 'Base de données déjà vide. Aucune donnée à supprimer.';
    }

    return 'Suppression réussie:\n${items.join('\n')}';
  }
}
