import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/notification_service.dart';
import '../../data/models/transaction_model.dart';
import '../../core/utils/app_logger.dart';

/// Service pour gérer les alertes (budget, transactions, solde)
class AlertService {
  static final AlertService _instance = AlertService._internal();
  final NotificationService _notificationService = NotificationService();

  factory AlertService() {
    return _instance;
  }

  AlertService._internal();

  /// Vérifier si budget est dépassé et envoyer alerte
  Future<void> checkBudgetAlert({
    required String category,
    required double budgetLimit,
    required double currentSpent,
  }) async {
    try {
      final percentageUsed = (currentSpent / budgetLimit) * 100;

      // Alerte à 80%
      if (percentageUsed >= 80 && percentageUsed < 90) {
        await _notificationService.sendTestNotification(
          title: '⚠️ Budget $category à 80%',
          body:
              'Vous avez utilisé ${percentageUsed.toStringAsFixed(0)}% de votre budget',
        );
      }

      // Alerte à 90%
      if (percentageUsed >= 90 && percentageUsed < 100) {
        await _notificationService.sendTestNotification(
          title: '🔴 Budget $category à 90%',
          body: 'Attention! Vous approchez de la limite',
        );
      }

      // Dépassement
      if (percentageUsed >= 100) {
        final excess = currentSpent - budgetLimit;
        await _notificationService.sendTestNotification(
          title: '❌ Budget $category DÉPASSÉ',
          body: 'Vous avez dépassé de ${excess.toStringAsFixed(0)} FCFA',
        );
      }

      AppLogger.info(
        'Budget alert checked for $category: ${percentageUsed.toStringAsFixed(1)}%',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check budget alert', e, stackTrace);
    }
  }

  /// Alerte nouvelle transaction importante
  Future<void> checkLargeTransactionAlert({
    required TransactionModel transaction,
    required double monthlyAverageSpending,
  }) async {
    try {
      // Si dépense > 2x moyenne mensuelle
      if (transaction.type == TransactionType.expense &&
          transaction.amount > (monthlyAverageSpending * 2)) {
        await _notificationService.sendTestNotification(
          title: '💰 Transaction importante',
          body:
              '${transaction.title}: ${transaction.amount.toStringAsFixed(0)} FCFA',
        );
      }

      AppLogger.info('Large transaction alert for: ${transaction.title}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check large transaction alert', e, stackTrace);
    }
  }

  /// Alerte solde bas
  Future<void> checkLowBalanceAlert({
    required double currentBalance,
    required double warningThreshold,
  }) async {
    try {
      if (currentBalance > 0 && currentBalance <= warningThreshold) {
        await _notificationService.sendTestNotification(
          title: '⚠️ Solde Bas',
          body: 'Votre solde actuel: ${currentBalance.toStringAsFixed(0)} FCFA',
        );
      }

      AppLogger.info('Low balance alert checked: $currentBalance');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check low balance alert', e, stackTrace);
    }
  }

  /// Alerte synchronisation réussie
  Future<void> syncCompletedAlert({required int transactionCount}) async {
    try {
      await _notificationService.sendTestNotification(
        title: '✅ Synchronisation complète',
        body:
            '$transactionCount transaction${transactionCount > 1 ? 's' : ''} synchronisée${transactionCount > 1 ? 's' : ''}',
      );

      AppLogger.info('Sync completed alert: $transactionCount transactions');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to send sync completed alert', e, stackTrace);
    }
  }

  /// Alerte erreur synchronisation
  Future<void> syncFailedAlert({required String errorMessage}) async {
    try {
      await _notificationService.sendTestNotification(
        title: '❌ Erreur de synchronisation',
        body: errorMessage,
      );

      AppLogger.error('Sync failed alert sent', Exception(errorMessage), null);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to send sync failed alert', e, stackTrace);
    }
  }

  /// Alerte paiement facture due (à venir)
  Future<void> billDueAlert({
    required String billName,
    required double amount,
    required DateTime dueDate,
  }) async {
    try {
      final daysUntilDue = dueDate.difference(DateTime.now()).inDays;

      if (daysUntilDue <= 7 && daysUntilDue > 0) {
        await _notificationService.sendTestNotification(
          title: '📋 Facture à payer bientôt',
          body:
              '$billName: ${amount.toStringAsFixed(0)} FCFA dans $daysUntilDue jour${daysUntilDue > 1 ? 's' : ''}',
        );
      } else if (daysUntilDue == 0) {
        await _notificationService.sendTestNotification(
          title: '🔔 Facture DUE AUJOURD\'HUI',
          body: '$billName: ${amount.toStringAsFixed(0)} FCFA',
        );
      }

      AppLogger.info('Bill due alert for: $billName');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check bill due alert', e, stackTrace);
    }
  }

  /// Configuration des alertes (à stocker dans SharedPreferences)
  Future<void> configureAlerts({
    required bool enableBudgetAlerts,
    required bool enableLowBalanceAlerts,
    required bool enableLargeTransactionAlerts,
    required bool enableSyncAlerts,
    required double lowBalanceThreshold,
  }) async {
    try {
      // À implémenter avec SharedPreferences
      AppLogger.info('Alerts configured');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to configure alerts', e, stackTrace);
    }
  }
}

/// Provider pour le service d'alerte
final alertServiceProvider = Provider<AlertService>((ref) {
  return AlertService();
});

/// État des paramètres d'alerte
class AlertSettingsState {
  final bool enableBudgetAlerts;
  final bool enableLowBalanceAlerts;
  final bool enableLargeTransactionAlerts;
  final bool enableSyncAlerts;
  final double lowBalanceThreshold;
  final bool enableBillDueAlerts;

  AlertSettingsState({
    this.enableBudgetAlerts = true,
    this.enableLowBalanceAlerts = true,
    this.enableLargeTransactionAlerts = true,
    this.enableSyncAlerts = true,
    this.lowBalanceThreshold = 50000, // 50k FCFA par défaut
    this.enableBillDueAlerts = true,
  });

  AlertSettingsState copyWith({
    bool? enableBudgetAlerts,
    bool? enableLowBalanceAlerts,
    bool? enableLargeTransactionAlerts,
    bool? enableSyncAlerts,
    double? lowBalanceThreshold,
    bool? enableBillDueAlerts,
  }) {
    return AlertSettingsState(
      enableBudgetAlerts: enableBudgetAlerts ?? this.enableBudgetAlerts,
      enableLowBalanceAlerts:
          enableLowBalanceAlerts ?? this.enableLowBalanceAlerts,
      enableLargeTransactionAlerts:
          enableLargeTransactionAlerts ?? this.enableLargeTransactionAlerts,
      enableSyncAlerts: enableSyncAlerts ?? this.enableSyncAlerts,
      lowBalanceThreshold: lowBalanceThreshold ?? this.lowBalanceThreshold,
      enableBillDueAlerts: enableBillDueAlerts ?? this.enableBillDueAlerts,
    );
  }
}

/// StateNotifier pour les paramètres d'alerte
class AlertSettingsNotifier extends StateNotifier<AlertSettingsState> {
  AlertSettingsNotifier() : super(AlertSettingsState());

  void toggleBudgetAlerts(bool value) {
    state = state.copyWith(enableBudgetAlerts: value);
  }

  void toggleLowBalanceAlerts(bool value) {
    state = state.copyWith(enableLowBalanceAlerts: value);
  }

  void toggleLargeTransactionAlerts(bool value) {
    state = state.copyWith(enableLargeTransactionAlerts: value);
  }

  void toggleSyncAlerts(bool value) {
    state = state.copyWith(enableSyncAlerts: value);
  }

  void toggleBillDueAlerts(bool value) {
    state = state.copyWith(enableBillDueAlerts: value);
  }

  void setLowBalanceThreshold(double value) {
    state = state.copyWith(lowBalanceThreshold: value);
  }
}

/// Provider pour les paramètres d'alerte
final alertSettingsProvider =
    StateNotifierProvider<AlertSettingsNotifier, AlertSettingsState>((ref) {
      return AlertSettingsNotifier();
    });
