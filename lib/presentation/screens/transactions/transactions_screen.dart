import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/screens/transactions/add_transaction_screen.dart';
import 'package:fin_trace/presentation/screens/transactions/transaction_filter_screen.dart';
import 'package:fin_trace/presentation/widgets/transaction_filter_widget.dart';
import 'package:fin_trace/presentation/widgets/status_widgets.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late TransactionFilter _currentFilter;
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
    final authState = ref.read(firebaseAuthProvider);
    final user = authState.maybeWhen(data: (u) => u, orElse: () => null);
    if (user == null) return;

    _defaultAccountSub?.close();
    // NOTE: On ne filtre plus automatiquement par accountId pour afficher
    // toutes les transactions (banque + Mobile Money) par défaut.
    // L'utilisateur peut appliquer manuellement un filtre depuis l'écran de filtres.
    _defaultAccountSub = ref.listenManual(defaultAccountProvider(user.uid), (
      previous,
      next,
    ) {
      final account = next.maybeWhen(data: (a) => a, orElse: () => null);
      if (!mounted) return;
      if (account == null) return;
      // Ne plus appliquer automatiquement le filtre accountId
      // pour afficher toutes les transactions par défaut
      AppLogger.info(
        'ℹ️ Compte par défaut détecté: ${account.name} - Pas de filtre auto appliqué',
      );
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

  void _showExportOptions() {
    final filteredTransactionsAsync = ref.read(
      filteredTransactionsProvider(_currentFilter),
    );

    showModalBottomSheet(
      context: context,
      builder: (context) => ExportActionsBottomSheet(
        userEmail:
            ref.read(firebaseAuthProvider).value?.email ??
            'utilisateur@fintrace.app',
        transactions: filteredTransactionsAsync.maybeWhen(
          data: (transactions) => transactions,
          orElse: () => <TransactionModel>[],
        ),
        month: DateFormat('yyyy-MM').format(DateTime.now()),
      ),
    );
  }

  void _resetFilters() {
    setState(() {
      _currentFilter = TransactionFilter();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Regarder les transactions filtrées
    final filteredTransactionsAsync = ref.watch(
      filteredTransactionsProvider(_currentFilter),
    );

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: Column(
        children: [
          // Afficher les filtres appliqués
          if (!_currentFilter.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.secondaryColor.withValues(alpha: 0.1),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.secondaryColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      children: [
                        if (_currentFilter.startDate != null)
                          Chip(
                            label: Text(
                              'Depuis: ${DateFormat('dd/MM').format(_currentFilter.startDate!)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onDeleted: () {
                              _resetFilters();
                            },
                          ),
                        if (_currentFilter.endDate != null)
                          Chip(
                            label: Text(
                              'Jusqu\'au: ${DateFormat('dd/MM').format(_currentFilter.endDate!)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onDeleted: () {
                              _resetFilters();
                            },
                          ),
                        if (_currentFilter.category != null)
                          Chip(
                            label: Text(
                              _currentFilter.category!,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onDeleted: () {
                              _resetFilters();
                            },
                          ),
                        if (_currentFilter.type != null)
                          Chip(
                            label: Text(
                              _currentFilter.type == TransactionType.income
                                  ? 'Revenu'
                                  : 'Dépense',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onDeleted: () {
                              _resetFilters();
                            },
                          ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetFilters,
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Réinitialiser'),
                  ),
                ],
              ),
            ),
          // Liste des transactions
          Expanded(
            child: filteredTransactionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, st) => _buildErrorState(error),
              data: (transactions) {
                if (transactions.isEmpty) {
                  return _buildModernEmptyState();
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
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 16,
                  ),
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
                        // En-tête date moderne
                        _buildDateHeader(date, dailyTransactions),
                        // Transactions du jour
                        ...dailyTransactions.map(
                          (transaction) =>
                              _buildModernTransactionCard(transaction),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _buildModernFAB(),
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
                'Transactions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Suivez vos mouvements',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // Bouton export
        IconButton(
          onPressed: _showExportOptions,
          icon: const Icon(Icons.download),
          color: Colors.grey[600],
          tooltip: 'Exporter les transactions',
        ),
        // Bouton filtres
        IconButton(
          onPressed: _openFilterScreen,
          icon: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.filter_list, color: Colors.grey[600]),
              if (!_currentFilter.isEmpty)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                  ),
                ),
            ],
          ),
          tooltip: 'Filtres avancés',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDateHeader(String date, List<TransactionModel> transactions) {
    final totalIncome = transactions
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final totalExpense = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final balance = totalIncome - totalExpense;

    return Container(
      margin: const EdgeInsets.only(bottom: 12, top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[50]!, Colors.purple[50]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.calendar_today,
              color: AppColors.primaryColor,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              date,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: balance >= 0
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${balance >= 0 ? '+' : ''}${balance.toStringAsFixed(0)} FCFA',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: balance >= 0 ? Colors.green[700] : Colors.red[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.error_outline, size: 48, color: Colors.red[700]),
          ),
          const SizedBox(height: 16),
          Text(
            'Erreur de chargement',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$error',
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              ref.invalidate(filteredTransactionsProvider);
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue[50]!, Colors.purple[50]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(
              _currentFilter.isEmpty
                  ? Icons.receipt_long_outlined
                  : Icons.filter_list_off,
              size: 64,
              color: AppColors.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _currentFilter.isEmpty
                ? 'Aucune transaction'
                : 'Aucune transaction trouvée',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _currentFilter.isEmpty
                ? 'Commencez à enregistrer vos\nrevenus et dépenses'
                : 'Essayez d\'autres critères de recherche',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 32),
          if (_currentFilter.isEmpty)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AddTransactionScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle transaction'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.clear),
              label: const Text('Réinitialiser les filtres'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModernTransactionCard(TransactionModel transaction) {
    final isIncome = transaction.type == TransactionType.income;
    final amountColor = isIncome ? Colors.green : Colors.red;
    final amountPrefix = isIncome ? '+' : '-';
    final icon = isIncome ? Icons.arrow_upward : Icons.arrow_downward;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showTransactionDetails(transaction),
          onLongPress: () => _showTransactionOptions(transaction),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon Container
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        amountColor.withValues(alpha: 0.15),
                        amountColor.withValues(alpha: 0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: amountColor, size: 24),
                ),
                const SizedBox(width: 16),

                // Transaction Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (transaction.description.isNotEmpty)
                        Text(
                          transaction.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          transaction.category,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Amount
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$amountPrefix${transaction.amount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        color: amountColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (transaction.source != null)
                      Text(
                        transaction.source!,
                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernFAB() {
    return FloatingActionButton.extended(
      heroTag: 'transactions_fab',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const AddTransactionScreen()),
        );
      },
      icon: const Icon(Icons.add),
      label: const Text('Nouveau'),
      backgroundColor: AppColors.primaryColor,
      foregroundColor: Colors.white,
      elevation: 4,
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
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[200],
                      foregroundColor: Colors.black87,
                    ),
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
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AddTransactionScreen(transaction: transaction),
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
    final authState = ref.read(firebaseAuthProvider);
    authState.whenData((user) async {
      if (user != null) {
        // Utiliser le repository directement pour éviter la dépendance circulaire
        final repository = ref.read(firebaseTransactionRepositoryProvider);
        await repository.deleteTransaction(
          userId: user.uid,
          transactionId: transaction.id,
        );
        ref.read(transactionRefreshProvider.notifier).refresh();
        if (mounted) {
          AppSnackbar.showSuccess(context, 'Transaction supprimée avec succès');
        }
      }
    });
  }
}
