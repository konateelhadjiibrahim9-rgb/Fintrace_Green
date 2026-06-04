import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/presentation/providers/payment_method_provider.dart'
    as pm;

import 'package:fin_trace/core/constants/app_colors.dart';

class TransactionHistoryScreen extends ConsumerWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(pm.userPaymentTransactionsProvider);
    final paymentMethodsAsync = ref.watch(pm.userPaymentMethodsProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: transactionsAsync.when(
        data: (transactions) => paymentMethodsAsync.when(
          data: (paymentMethods) =>
              _buildContent(context, ref, transactions, paymentMethods),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) =>
              _buildContent(context, ref, transactions, []),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
              const SizedBox(height: 16),
              Text(
                'Erreur de chargement',
                style: TextStyle(fontSize: 18, color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildModernAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.receipt_long,
              color: AppColors.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Historique',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Vos paiements',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    List<PaymentTransaction> transactions,
    List<PaymentMethodModel> paymentMethods,
  ) {
    if (transactions.isEmpty) {
      return _buildEmptyState(context);
    }

    // Grouper les transactions par mois
    final groupedTransactions = _groupTransactionsByMonth(transactions);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(pm.userPaymentTransactionsProvider);
        ref.invalidate(pm.userPaymentMethodsProvider);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: groupedTransactions.length,
        itemBuilder: (context, index) {
          final monthYear = groupedTransactions.keys.elementAt(index);
          final monthTransactions = groupedTransactions[monthYear]!;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête du mois
              _buildMonthHeader(context, monthYear),

              // Transactions du mois
              ...monthTransactions.map(
                (transaction) => _buildTransactionCard(
                  context,
                  ref,
                  transaction,
                  paymentMethods,
                ),
              ),

              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Aucune transaction',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vos transactions apparaîtront ici',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pushNamed('/subscription');
            },
            icon: const Icon(Icons.workspace_premium, size: 18),
            label: const Text('Souscrire à un plan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthHeader(BuildContext context, String monthYear) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            monthYear,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    WidgetRef ref,
    PaymentTransaction transaction,
    List<PaymentMethodModel> paymentMethods,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        leading: _buildTransactionIcon(transaction.status),
        title: Text(
          transaction.description,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              _formatDate(transaction.createdAt),
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            Text(
              _formatAmount(transaction.amount, transaction.currency),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _getAmountColor(transaction.status),
              ),
            ),
          ],
        ),
        trailing: _buildStatusChip(transaction.status),
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('ID Transaction', transaction.id),
                if (transaction.externalTransactionId != null)
                  _buildDetailRow(
                    'ID Externe',
                    transaction.externalTransactionId!,
                  ),
                if (transaction.completedAt != null)
                  _buildDetailRow(
                    'Complétée le',
                    _formatDate(transaction.completedAt!),
                  ),
                _buildDetailRow(
                  'Méthode de paiement',
                  _getPaymentMethodType(
                    transaction.paymentMethodId,
                    paymentMethods,
                  ),
                ),
                if (transaction.subscriptionId != null)
                  _buildDetailRow('ID Abonnement', transaction.subscriptionId!),
                if (transaction.failureReason != null)
                  _buildDetailRow(
                    'Raison de l\'échec',
                    transaction.failureReason!,
                  ),

                const SizedBox(height: 16),

                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (transaction.status == PaymentStatus.pending)
                      TextButton.icon(
                        onPressed: () {
                          _showCancelDialog(context, ref, transaction);
                        },
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Annuler'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red[700],
                        ),
                      ),
                    if (transaction.status == PaymentStatus.completed)
                      TextButton.icon(
                        onPressed: () {
                          _showReceiptDialog(context, transaction);
                        },
                        icon: const Icon(Icons.receipt_outlined, size: 18),
                        label: const Text('Reçu'),
                      ),
                    TextButton(
                      onPressed: () {
                        _showDetailsDialog(context, transaction);
                      },
                      child: const Text('Détails'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionIcon(PaymentStatus status) {
    IconData icon;
    Color color;

    switch (status) {
      case PaymentStatus.completed:
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case PaymentStatus.pending:
        icon = Icons.access_time;
        color = Colors.orange;
        break;
      case PaymentStatus.processing:
        icon = Icons.sync;
        color = Colors.blue;
        break;
      case PaymentStatus.failed:
        icon = Icons.error;
        color = Colors.red;
        break;
      case PaymentStatus.cancelled:
        icon = Icons.cancel;
        color = Colors.grey;
        break;
      case PaymentStatus.refunded:
        icon = Icons.refresh;
        color = Colors.purple;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _buildStatusChip(PaymentStatus status) {
    String text;
    Color backgroundColor;
    Color textColor;

    switch (status) {
      case PaymentStatus.completed:
        text = 'Complétée';
        backgroundColor = Colors.green.withValues(alpha: 0.1);
        textColor = Colors.green;
        break;
      case PaymentStatus.pending:
        text = 'En attente';
        backgroundColor = Colors.orange.withValues(alpha: 0.1);
        textColor = Colors.orange;
        break;
      case PaymentStatus.processing:
        text = 'En cours';
        backgroundColor = Colors.blue.withValues(alpha: 0.1);
        textColor = Colors.blue;
        break;
      case PaymentStatus.failed:
        text = 'Échouée';
        backgroundColor = Colors.red.withValues(alpha: 0.1);
        textColor = Colors.red;
        break;
      case PaymentStatus.cancelled:
        text = 'Annulée';
        backgroundColor = Colors.grey.withValues(alpha: 0.1);
        textColor = Colors.grey;
        break;
      case PaymentStatus.refunded:
        text = 'Remboursée';
        backgroundColor = Colors.purple.withValues(alpha: 0.1);
        textColor = Colors.purple;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: textColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey[500],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, List<PaymentTransaction>> _groupTransactionsByMonth(
    List<PaymentTransaction> transactions,
  ) {
    final Map<String, List<PaymentTransaction>> grouped = {};

    for (final transaction in transactions) {
      final monthYear = _formatMonthYear(transaction.createdAt);

      if (!grouped.containsKey(monthYear)) {
        grouped[monthYear] = [];
      }

      grouped[monthYear]!.add(transaction);
    }

    // Trier les mois par ordre décroissant
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    final Map<String, List<PaymentTransaction>> sortedGrouped = {};
    for (final key in sortedKeys) {
      sortedGrouped[key] = grouped[key]!;
    }

    return sortedGrouped;
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMMM yyyy à HH:mm', 'fr_FR').format(date);
  }

  String _formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy', 'fr_FR').format(date);
  }

  String _formatAmount(double amount, String currency) {
    return '${amount.toStringAsFixed(0)} $currency';
  }

  Color _getAmountColor(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.completed:
        return Colors.green;
      case PaymentStatus.pending:
      case PaymentStatus.processing:
        return Colors.orange;
      case PaymentStatus.failed:
      case PaymentStatus.cancelled:
        return Colors.red;
      case PaymentStatus.refunded:
        return Colors.purple;
    }
  }

  String _getPaymentMethodType(
    String paymentMethodId,
    List<PaymentMethodModel> paymentMethods,
  ) {
    try {
      final method = paymentMethods.firstWhere(
        (m) => m.id == paymentMethodId,
        orElse: () => PaymentMethodModel(
          id: '',
          userId: '',
          name: 'Méthode inconnue',
          type: PaymentMethodType.mobileMoney,
          isDefault: false,
          isActive: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      return method.displayName;
    } catch (e) {
      return 'Méthode de paiement';
    }
  }

  void _showCancelDialog(
    BuildContext context,
    WidgetRef ref,
    PaymentTransaction transaction,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler la transaction'),
        content: const Text(
          'Êtes-vous sûr de vouloir annuler cette transaction ? Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Non'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final repository = ref.read(pm.paymentMethodRepositoryProvider);
                await repository.updatePaymentTransactionStatus(
                  transactionId: transaction.id,
                  status: PaymentStatus.cancelled,
                );
                ref.invalidate(pm.userPaymentTransactionsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Transaction annulée avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de l\'annulation: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );
  }

  void _showReceiptDialog(
    BuildContext context,
    PaymentTransaction transaction,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reçu de paiement'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Description', transaction.description),
              _buildDetailRow(
                'Montant',
                _formatAmount(transaction.amount, transaction.currency),
              ),
              _buildDetailRow('Date', _formatDate(transaction.createdAt)),
              if (transaction.completedAt != null)
                _buildDetailRow(
                  'Complétée le',
                  _formatDate(transaction.completedAt!),
                ),
              _buildDetailRow('Statut', 'Complétée'),
              _buildDetailRow('ID Transaction', transaction.id),
              if (transaction.externalTransactionId != null)
                _buildDetailRow(
                  'ID Externe',
                  transaction.externalTransactionId!,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Fonctionnalité de téléchargement PDF bientôt disponible',
                  ),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Télécharger'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showDetailsDialog(
    BuildContext context,
    PaymentTransaction transaction,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Détails de la transaction'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('ID Transaction', transaction.id),
              _buildDetailRow('Description', transaction.description),
              _buildDetailRow(
                'Montant',
                _formatAmount(transaction.amount, transaction.currency),
              ),
              _buildDetailRow('Devise', transaction.currency),
              _buildDetailRow('Statut', transaction.status.name),
              _buildDetailRow('Créée le', _formatDate(transaction.createdAt)),
              if (transaction.completedAt != null)
                _buildDetailRow(
                  'Complétée le',
                  _formatDate(transaction.completedAt!),
                ),
              _buildDetailRow(
                'ID Méthode de paiement',
                transaction.paymentMethodId,
              ),
              if (transaction.subscriptionId != null)
                _buildDetailRow('ID Abonnement', transaction.subscriptionId!),
              if (transaction.externalTransactionId != null)
                _buildDetailRow(
                  'ID Externe',
                  transaction.externalTransactionId!,
                ),
              if (transaction.failureReason != null)
                _buildDetailRow(
                  'Raison de l\'échec',
                  transaction.failureReason!,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}
