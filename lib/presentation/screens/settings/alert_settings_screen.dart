import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/presentation/widgets/optimized_widgets.dart';

class AlertSettings {
  final bool enableBudgetAlerts;
  final bool enableLowBalanceAlerts;
  final bool enableLargeTransactionAlerts;
  final bool enableBillReminders;
  final bool enableSyncNotifications;
  final double lowBalanceThreshold;
  final double largeTransactionThreshold;

  const AlertSettings({
    this.enableBudgetAlerts = true,
    this.enableLowBalanceAlerts = true,
    this.enableLargeTransactionAlerts = true,
    this.enableBillReminders = true,
    this.enableSyncNotifications = true,
    this.lowBalanceThreshold = 10000.0,
    this.largeTransactionThreshold = 50000.0,
  });

  AlertSettings copyWith({
    bool? enableBudgetAlerts,
    bool? enableLowBalanceAlerts,
    bool? enableLargeTransactionAlerts,
    bool? enableBillReminders,
    bool? enableSyncNotifications,
    double? lowBalanceThreshold,
    double? largeTransactionThreshold,
  }) {
    return AlertSettings(
      enableBudgetAlerts: enableBudgetAlerts ?? this.enableBudgetAlerts,
      enableLowBalanceAlerts:
          enableLowBalanceAlerts ?? this.enableLowBalanceAlerts,
      enableLargeTransactionAlerts:
          enableLargeTransactionAlerts ?? this.enableLargeTransactionAlerts,
      enableBillReminders: enableBillReminders ?? this.enableBillReminders,
      enableSyncNotifications:
          enableSyncNotifications ?? this.enableSyncNotifications,
      lowBalanceThreshold: lowBalanceThreshold ?? this.lowBalanceThreshold,
      largeTransactionThreshold:
          largeTransactionThreshold ?? this.largeTransactionThreshold,
    );
  }
}

class AlertSettingsNotifier extends StateNotifier<AlertSettings> {
  AlertSettingsNotifier() : super(const AlertSettings());

  void updateSettings(AlertSettings newSettings) {
    state = newSettings;
  }

  void toggleBudgetAlerts(bool value) {
    state = state.copyWith(enableBudgetAlerts: value);
  }

  void toggleLowBalanceAlerts(bool value) {
    state = state.copyWith(enableLowBalanceAlerts: value);
  }

  void toggleLargeTransactionAlerts(bool value) {
    state = state.copyWith(enableLargeTransactionAlerts: value);
  }

  void toggleBillReminders(bool value) {
    state = state.copyWith(enableBillReminders: value);
  }

  void toggleSyncNotifications(bool value) {
    state = state.copyWith(enableSyncNotifications: value);
  }

  void updateLowBalanceThreshold(double value) {
    state = state.copyWith(lowBalanceThreshold: value);
  }

  void updateLargeTransactionThreshold(double value) {
    state = state.copyWith(largeTransactionThreshold: value);
  }
}

final alertSettingsProvider =
    StateNotifierProvider<AlertSettingsNotifier, AlertSettings>(
      (ref) => AlertSettingsNotifier(),
    );

class AlertSettingsScreen extends ConsumerStatefulWidget {
  const AlertSettingsScreen({super.key});

  @override
  ConsumerState<AlertSettingsScreen> createState() =>
      _AlertSettingsScreenState();
}

class _AlertSettingsScreenState extends ConsumerState<AlertSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final alertSettings = ref.watch(alertSettingsProvider);
    final notifier = ref.read(alertSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres d\'Alertes'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Alertes Budget
            AnimatedCard(
              delay: const Duration(milliseconds: 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.pie_chart, color: AppColors.primaryColor),
                      const SizedBox(width: 12),
                      Text(
                        'Alertes Budget',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Activer les alertes budget'),
                    subtitle: const Text(
                      'Recevez des notifications quand vous approchez de vos limites',
                    ),
                    value: alertSettings.enableBudgetAlerts,
                    onChanged: notifier.toggleBudgetAlerts,
                    activeThumbColor: AppColors.primaryColor,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section Solde Bas
            AnimatedCard(
              delay: const Duration(milliseconds: 200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet,
                        color: AppColors.primaryColor,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Solde Bas',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Alertes solde bas'),
                    subtitle: const Text(
                      'Soyez alerté quand votre solde est faible',
                    ),
                    value: alertSettings.enableLowBalanceAlerts,
                    onChanged: notifier.toggleLowBalanceAlerts,
                    activeThumbColor: AppColors.primaryColor,
                  ),
                  if (alertSettings.enableLowBalanceAlerts) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seuil d\'alerte: ${alertSettings.lowBalanceThreshold.toInt()} FCFA',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          Slider(
                            value: alertSettings.lowBalanceThreshold,
                            min: 1000,
                            max: 100000,
                            divisions: 99,
                            activeColor: AppColors.primaryColor,
                            onChanged: notifier.updateLowBalanceThreshold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section Transactions Importantes
            AnimatedCard(
              delay: const Duration(milliseconds: 300),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.trending_up, color: AppColors.primaryColor),
                      const SizedBox(width: 12),
                      Text(
                        'Transactions Importantes',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Alertes transactions importantes'),
                    subtitle: const Text(
                      'Soyez notifié des transactions inhabituelles',
                    ),
                    value: alertSettings.enableLargeTransactionAlerts,
                    onChanged: notifier.toggleLargeTransactionAlerts,
                    activeThumbColor: AppColors.primaryColor,
                  ),
                  if (alertSettings.enableLargeTransactionAlerts) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seuil d\'alerte: ${alertSettings.largeTransactionThreshold.toInt()} FCFA',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          Slider(
                            value: alertSettings.largeTransactionThreshold,
                            min: 10000,
                            max: 500000,
                            divisions: 98,
                            activeColor: AppColors.primaryColor,
                            onChanged: notifier.updateLargeTransactionThreshold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section Synchronisation
            AnimatedCard(
              delay: const Duration(milliseconds: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.sync, color: AppColors.primaryColor),
                      const SizedBox(width: 12),
                      Text(
                        'Synchronisation',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Notifications de sync'),
                    subtitle: const Text(
                      'Soyez notifié lors de la synchronisation',
                    ),
                    value: alertSettings.enableSyncNotifications,
                    onChanged: notifier.toggleSyncNotifications,
                    activeThumbColor: AppColors.primaryColor,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section Rappels
            AnimatedCard(
              delay: const Duration(milliseconds: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.notification_important,
                        color: AppColors.primaryColor,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Rappels',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Rappels de factures'),
                    subtitle: const Text(
                      'Recevez des rappels pour vos factures à venir',
                    ),
                    value: alertSettings.enableBillReminders,
                    onChanged: notifier.toggleBillReminders,
                    activeThumbColor: AppColors.primaryColor,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Bouton de test
            AnimatedButton(
              onPressed: () {
                OptimizedSnackBar.info(
                  context,
                  'Test d\'alerte envoyé avec succès!',
                );
              },
              backgroundColor: AppColors.primaryColor,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_active),
                  SizedBox(width: 8),
                  Text('Tester les alertes'),
                ],
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
