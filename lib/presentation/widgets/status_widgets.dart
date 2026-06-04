import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/sync_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/export_provider.dart';
import '../../data/models/transaction_model.dart';

/// Widget pour afficher le statut de la synchronisation
class SyncStatusWidget extends ConsumerWidget {
  const SyncStatusWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);

    // Ne pas afficher si pas de transactions en attente
    if (!syncState.hasPendingTransactions) {
      return SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.amber[50],
      child: Row(
        children: [
          Icon(Icons.cloud_sync, color: Colors.amber[900]),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Mode Hors Ligne',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber[900],
                  ),
                ),
                Text(
                  '${syncState.pendingCount} transaction${syncState.pendingCount > 1 ? 's' : ''} en attente de sync',
                  style: TextStyle(fontSize: 12, color: Colors.amber[700]),
                ),
              ],
            ),
          ),
          if (syncState.isCurrentlySyncing)
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            ElevatedButton(
              onPressed: () {
                ref.read(syncProvider.notifier).syncPendingTransactions();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[900],
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: Text('Sync', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

/// Widget pour afficher les actions principales
class PrimaryActionsWidget extends ConsumerWidget {
  const PrimaryActionsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationState = ref.watch(notificationProvider);
    final syncState = ref.watch(syncProvider);
    final exportState = ref.watch(exportProvider);

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre
          Text(
            'Actions Principales',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          SizedBox(height: 16),

          // Notifications
          ListTile(
            leading: Icon(Icons.notifications),
            title: Text('Notifications'),
            subtitle: notificationState.isInitialized
                ? Text(
                    'Token: ${notificationState.fcmToken?.substring(0, 20)}...',
                  )
                : Text('Non initialisées'),
            trailing: Icon(Icons.arrow_forward),
            onTap: !notificationState.isInitialized
                ? null
                : () {
                    // Afficher dialog pour test notification
                    _showNotificationTestDialog(context, ref);
                  },
          ),

          SizedBox(height: 8),

          // Synchronisation
          ListTile(
            leading: Icon(Icons.sync),
            title: Text('Synchronisation'),
            subtitle: Text(
              syncState.hasPendingTransactions
                  ? '${syncState.pendingCount} en attente'
                  : 'À jour',
            ),
            trailing: syncState.isCurrentlySyncing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.arrow_forward),
            enabled: !syncState.isCurrentlySyncing,
            onTap: syncState.isCurrentlySyncing
                ? null
                : () {
                    ref.read(syncProvider.notifier).syncPendingTransactions();
                  },
          ),

          SizedBox(height: 8),

          // Export
          ListTile(
            leading: Icon(Icons.download),
            title: Text('Export/Rapport'),
            subtitle: exportState.isExporting
                ? Text('En cours...')
                : Text('PDF, CSV, Backup'),
            trailing: exportState.isExporting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.arrow_forward),
            onTap: !exportState.isExporting ? () {} : null,
          ),
        ],
      ),
    );
  }

  void _showNotificationTestDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Test Notification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Titre',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(notificationProvider.notifier)
                  .sendTestNotification(
                    title: 'Alerte Budget',
                    body: 'Vous avez dépassé votre budget!',
                  );
              Navigator.pop(context);
            },
            child: Text('Envoyer'),
          ),
        ],
      ),
    );
  }
}

/// Widget pour afficher le statut d'export
class ExportStatusWidget extends ConsumerWidget {
  const ExportStatusWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exportState = ref.watch(exportProvider);

    if (exportState.exportError != null) {
      return Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red[50],
          border: Border.all(color: Colors.red),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                exportState.exportError ?? 'Erreur d\'export',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
    }

    if (exportState.successMessage != null) {
      return Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green[50],
          border: Border.all(color: Colors.green),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                exportState.successMessage ?? 'Export réussi',
                style: TextStyle(color: Colors.green),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox.shrink();
  }
}

/// Bottom Sheet pour actions export
class ExportActionsBottomSheet extends ConsumerWidget {
  final String userEmail;
  final List transactions;
  final String month;

  const ExportActionsBottomSheet({
    super.key,
    required this.userEmail,
    required this.transactions,
    required this.month,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exportState = ref.watch(exportProvider);

    return Container(
      padding: EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Exporter Données',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          SizedBox(height: 24),
          ListTile(
            leading: Icon(Icons.picture_as_pdf),
            title: Text('Exporter en PDF'),
            subtitle: Text('Rapport détaillé avec graphiques'),
            onTap: exportState.isExporting
                ? null
                : () {
                    ref
                        .read(exportProvider.notifier)
                        .exportToPDF(
                          userEmail: userEmail,
                          transactions: transactions.cast<TransactionModel>(),
                          month: month,
                        );
                  },
            trailing: exportState.isExporting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
          ListTile(
            leading: Icon(Icons.table_chart),
            title: Text('Exporter en CSV'),
            subtitle: Text('Tableau Excel compatible'),
            onTap: exportState.isExporting
                ? null
                : () {
                    ref
                        .read(exportProvider.notifier)
                        .exportToCSV(
                          userEmail: userEmail,
                          transactions: transactions.cast<TransactionModel>(),
                          month: month,
                        );
                  },
            trailing: exportState.isExporting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
          ListTile(
            leading: Icon(Icons.backup),
            title: Text('Backup JSON'),
            subtitle: Text('Sauvegarde complète'),
            onTap: exportState.isExporting
                ? null
                : () {
                    ref
                        .read(exportProvider.notifier)
                        .exportToJSON(
                          userEmail: userEmail,
                          transactions: transactions.cast<TransactionModel>(),
                        );
                  },
            trailing: exportState.isExporting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
