import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/constants/app_strings.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/screens/transactions/add_transaction_screen.dart';
import 'package:fin_trace/presentation/screens/transactions/transaction_filter_screen.dart';
import 'package:fin_trace/presentation/widgets/transaction_filter_widget.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late TransactionFilter _currentFilter;
  bool _showFilters = false;
  ProviderSubscription<AsyncValue<dynamic>>? _defaultAccountSub;

  @override
  void initState() {
    super.initState();
    _currentFilter = TransactionFilter();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupAuthListener();
    });
  }

  void _setupAuthListener() {
    ref.listen(firebaseAuthProvider, (previous, next) {
      final user = next.maybeWhen(data: (u) => u, orElse: () => null);
      if (user == null) return;

      _defaultAccountSub?.close();
      // NOTE: On ne filtre plus automatiquement par accountId pour afficher
      // toutes les transactions (banque + Mobile Money) par défaut.
      _defaultAccountSub = ref.listenManual(defaultAccountProvider(user.uid), (
        previous,
        next,
      ) {
        final account = next.maybeWhen(data: (a) => a, orElse: () => null);
        if (!mounted) return;
        if (account == null) return;
        // Ne plus appliquer automatiquement le filtre accountId
        AppLogger.info(
          'ℹ️ Compte par défaut détecté: ${account.name} - Pas de filtre auto',
        );
      });
    });
  }

  @override
  void dispose() {
    _defaultAccountSub?.close();
    super.dispose();
  }

  void _applyFilter(TransactionFilter filter) {
    setState(() {
      _currentFilter = filter;
      _showFilters = false;
    });
  }

  void _openFilterScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TransactionFilterScreen(onFilterApplied: _applyFilter),
      ),
    );
  }

  void _resetFilters() {
    setState(() {
      _currentFilter = TransactionFilter();
      _showFilters = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Regarder les transactions filtrées
    final filteredTransactionsAsync = ref.watch(
      filteredTransactionsProvider(_currentFilter),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.transactions),
        centerTitle: true,
        elevation: 0,
        actions: [
          // Bouton filtres
          Tooltip(
            message: 'Filtres avancés',
            child: IconButton(
              onPressed: _openFilterScreen,
              icon: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.filter_list),
                  if (!_currentFilter.isEmpty)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.secondaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Bouton ajouter
          Tooltip(
            message: 'Nouvelle transaction',
            child: IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AddTransactionScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de filtres compacts
          if (_showFilters)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
              ),
              child: TransactionFilterWidget(
                showFullScreen: false,
                onFilterApplied: _applyFilter,
                onReset: _resetFilters,
              ),
            ),
          // Liste des transactions
          Expanded(
            child: filteredTransactionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, st) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text('Erreur: $error'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        // Retry fetching transactions
                      },
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
              data: (transactions) {
                if (transactions.isEmpty) {
                  return _buildEmptyState();
                }

                // Grouper par date
                final groupedByDate = <String, List<TransactionModel>>{};
                for (var transaction in transactions) {
                  final key = DateFormat(
                    'dd/MM/yyyy',
                  ).format(transaction.date.toDate());
                  groupedByDate[key] = [
                    ...(groupedByDate[key] ?? []),
                    transaction,
                  ];
                }

                return ListView.builder(
                  itemCount: groupedByDate.length,
                  itemBuilder: (context, index) {
                    final date = groupedByDate.keys
                        .toList()
                        .reversed
                        .toList()[index];
                    final dailyTransactions = groupedByDate[date]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // En-tête date
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            date,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        // Transactions du jour
                        ...dailyTransactions.map(
                          (transaction) => _buildTransactionCard(transaction),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _currentFilter.isEmpty
                ? 'Aucune transaction'
                : 'Aucune transaction correspondant aux filtres',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          if (_currentFilter.isEmpty)
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AddTransactionScreen(),
                  ),
                );
              },
              child: const Text('Ajouter une transaction'),
            )
          else
            OutlinedButton(
              onPressed: _resetFilters,
              child: const Text('Réinitialiser les filtres'),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(TransactionModel transaction) {
    final isIncome = transaction.type == TransactionType.income;
    final amountColor = isIncome ? Colors.green : Colors.red;
    final amountPrefix = isIncome ? '+' : '-';

    return ListTile(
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
          isIncome ? Icons.arrow_upward : Icons.arrow_downward,
          color: amountColor,
        ),
      ),
      title: Text(transaction.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(transaction.description),
          const SizedBox(height: 4),
          Chip(
            label: Text(transaction.category),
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
            '$amountPrefix${transaction.amount.toStringAsFixed(2)} FCFA',
            style: TextStyle(color: amountColor, fontWeight: FontWeight.bold),
          ),
          if (transaction.source != null)
            Text(
              transaction.source!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
      onTap: () {
        _showTransactionDetails(transaction);
      },
      onLongPress: () {
        _showTransactionOptions(transaction);
      },
    );
  }

  void _showTransactionDetails(TransactionModel transaction) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Détails de la transaction',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            _buildDetailRow('Titre', transaction.title),
            _buildDetailRow('Description', transaction.description),
            _buildDetailRow('Catégorie', transaction.category),
            _buildDetailRow(
              'Type',
              transaction.type == TransactionType.income ? 'Revenu' : 'Dépense',
            ),
            _buildDetailRow(
              'Montant',
              '${transaction.amount.toStringAsFixed(2)} FCFA',
            ),
            _buildDetailRow(
              'Date',
              DateFormat(
                'dd/MM/yyyy - HH:mm',
              ).format(transaction.date.toDate()),
            ),
            if (transaction.source != null)
              _buildDetailRow('Source', transaction.source!),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: const Text('Fermer'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _showTransactionOptions(transaction);
                    },
                    child: const Text('Actions'),
                  ),
                ),
              ],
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

  void _showTransactionOptions(TransactionModel transaction) {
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
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Fonctionnalité de modification bientôt disponible',
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Dupliquer'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Fonctionnalité de duplication bientôt disponible',
                    ),
                  ),
                );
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
                _confirmDelete(transaction);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(TransactionModel transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer?'),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer "${transaction.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteTransaction(transaction);
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteTransaction(TransactionModel transaction) {
    final authState = ref.watch(firebaseAuthProvider);
    authState.whenData((user) async {
      if (user != null) {
        // Utiliser le repository directement pour éviter la dépendance circulaire
        final repository = ref.read(firebaseTransactionRepositoryProvider);
        await repository.deleteTransaction(
          userId: user.uid,
          transactionId: transaction.id,
        );
        if (mounted) {
          AppSnackbar.showSuccess(context, 'Transaction supprimée avec succès');
        }
      }
    });
  }
}
