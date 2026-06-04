import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:fin_trace/data/models/recurring_transaction_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/presentation/providers/recurring_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_provider.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';

class RecurringTransactionsScreen extends ConsumerStatefulWidget {
  const RecurringTransactionsScreen({super.key});

  @override
  ConsumerState<RecurringTransactionsScreen> createState() =>
      _RecurringTransactionsScreenState();
}

class _RecurringTransactionsScreenState
    extends ConsumerState<RecurringTransactionsScreen> {
  @override
  Widget build(BuildContext context) {
    final recurringTransactionsAsync = ref.watch(recurringTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions Récurrentes'),
        centerTitle: true,
        elevation: 0,
        actions: [
          Tooltip(
            message: 'Nouvelle transaction récurrente',
            child: IconButton(
              onPressed: () {
                _showCreateRecurringDialog();
              },
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: recurringTransactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Erreur: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  // Retry fetching
                },
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: (recurringList) {
          if (recurringList.isEmpty) {
            return _buildEmptyState();
          }

          // Grouper par statut (actif/inactif)
          final activeRecurring = recurringList
              .where((r) => r.isEnabled)
              .toList();
          final inactiveRecurring = recurringList
              .where((r) => !r.isEnabled)
              .toList();

          return SingleChildScrollView(
            child: Column(
              children: [
                // Section Actif
                if (activeRecurring.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Actif (${activeRecurring.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  ...activeRecurring.map(
                    (recurring) => _buildRecurringCard(recurring, context, ref),
                  ),
                  const SizedBox(height: 16),
                ],
                // Section Inactif
                if (inactiveRecurring.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.pause_circle,
                          color: Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Inactif (${inactiveRecurring.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  ...inactiveRecurring.map(
                    (recurring) => _buildRecurringCard(recurring, context, ref),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.repeat, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucune transaction récurrente',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              _showCreateRecurringDialog();
            },
            child: const Text('Créer une transaction récurrente'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringCard(
    RecurringTransactionModel recurring,
    BuildContext context,
    WidgetRef ref,
  ) {
    final isIncome = recurring.type == TransactionType.income;
    final amountColor = isIncome ? Colors.green : Colors.red;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Card(
        child: ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isIncome
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isIncome ? Icons.arrow_upward : Icons.repeat,
              color: amountColor,
            ),
          ),
          title: Text(recurring.title),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_getFrequencyLabel(recurring.frequency)),
              const SizedBox(height: 4),
              Chip(
                label: Text(recurring.category),
                visualDensity: VisualDensity.compact,
                backgroundColor: Colors.grey[200],
                labelStyle: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${recurring.amount.toStringAsFixed(2)} FCFA',
                style: TextStyle(
                  color: amountColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () {
                  _showRecurringOptions(recurring);
                },
                child: const Icon(Icons.more_vert, size: 16),
              ),
            ],
          ),
          onTap: () {
            _showRecurringDetails(recurring);
          },
        ),
      ),
    );
  }

  String _getFrequencyLabel(RecurrenceFrequency frequency) {
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return 'Chaque jour';
      case RecurrenceFrequency.weekly:
        return 'Chaque semaine';
      case RecurrenceFrequency.biweekly:
        return 'Tous les 2 semaines';
      case RecurrenceFrequency.monthly:
        return 'Chaque mois';
      case RecurrenceFrequency.quarterly:
        return 'Chaque trimestre';
      case RecurrenceFrequency.yearly:
        return 'Chaque année';
    }
  }

  void _showRecurringDetails(RecurringTransactionModel recurring) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Détails - ${recurring.title}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            _buildDetailRow(
              'Fréquence',
              _getFrequencyLabel(recurring.frequency),
            ),
            _buildDetailRow(
              'Montant',
              '${recurring.amount.toStringAsFixed(2)} FCFA',
            ),
            _buildDetailRow('Catégorie', recurring.category),
            _buildDetailRow(
              'Type',
              recurring.type == TransactionType.income ? 'Revenu' : 'Dépense',
            ),
            _buildDetailRow(
              'Début',
              DateFormat('dd/MM/yyyy').format(recurring.startDate),
            ),
            if (recurring.endDate != null)
              _buildDetailRow(
                'Fin',
                DateFormat('dd/MM/yyyy').format(recurring.endDate!),
              ),
            if (recurring.remainingCount != null)
              _buildDetailRow(
                'Exécutions restantes',
                '${recurring.remainingCount}',
              ),
            _buildDetailRow(
              'Statut',
              recurring.isEnabled ? 'Actif' : 'Inactif',
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  void _showRecurringOptions(RecurringTransactionModel recurring) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Modifier'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implémenter l'édition
              },
            ),
            ListTile(
              leading: recurring.isEnabled
                  ? const Icon(Icons.pause)
                  : const Icon(Icons.play_arrow),
              title: Text(recurring.isEnabled ? 'Mettre en pause' : 'Activer'),
              onTap: () {
                Navigator.pop(context);
                _toggleRecurringStatus(recurring);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(recurring);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _toggleRecurringStatus(RecurringTransactionModel recurring) {
    final user = ref.read(currentUserProvider);
    if (user != null) {
      ref
          .read(recurringTransactionNotifierProvider(user.uid).notifier)
          .updateRecurringTransaction(
            recurring.copyWith(isEnabled: !recurring.isEnabled),
          );
      AppSnackbar.showSuccess(
        context,
        recurring.isEnabled ? 'Mise en pause' : 'Activée',
      );
    }
  }

  void _confirmDelete(RecurringTransactionModel recurring) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer?'),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer "${recurring.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteRecurring(recurring);
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteRecurring(RecurringTransactionModel recurring) {
    final user = ref.read(currentUserProvider);
    if (user != null) {
      ref
          .read(recurringTransactionNotifierProvider(user.uid).notifier)
          .deleteRecurringTransaction(recurring.id);
      AppSnackbar.showSuccess(context, 'Transaction récurrente supprimée');
    }
  }

  void _showCreateRecurringDialog() {
    AppSnackbar.showInfo(context, 'Création en cours de développement');
  }
}
