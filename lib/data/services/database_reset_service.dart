import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/services/api_client.dart';

/// Service pour réinitialiser la base de données Firestore d'un utilisateur
/// Supprime toutes les données associées à l'utilisateur connecté
class DatabaseResetService {
  final FirebaseFirestore _firestore;
  final ApiClient _apiClient = ApiClient();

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
      final authOptions = await _apiClient.authenticatedOptions();
      final response = await _apiClient.post(
        '/accounts/me/reset',
        options: Options(headers: authOptions.headers),
      );
      final body = response.data;
      if (body is! Map || body['success'] != true || body['data'] is! Map) {
        throw StateError('Réponse de réinitialisation invalide');
      }
      final data = Map<String, dynamic>.from(body['data'] as Map);
      int count(String key) => (data[key] as num?)?.toInt() ?? 0;
      report.success = data['success'] == true;
      report.accountsDeleted = count('accountsDeleted');
      report.mobileMoneyAccountsDeleted = count('mobileMoneyAccountsDeleted');
      report.transactionsDeleted = count('transactionsDeleted');
      report.mobileMoneyTransactionsDeleted = count(
        'mobileMoneyTransactionsDeleted',
      );
      report.savingsGoalsDeleted = count('savingsGoalsDeleted');
      report.paymentHistoryDeleted = count('paymentHistoryDeleted');
      AppLogger.info('🎯 Réinitialisation backend terminée');
      return report;
    } catch (e, stackTrace) {
      AppLogger.error('❌ Erreur lors de la réinitialisation', e, stackTrace);
      report.success = false;
      report.errorMessage = e.toString();
      return report;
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
