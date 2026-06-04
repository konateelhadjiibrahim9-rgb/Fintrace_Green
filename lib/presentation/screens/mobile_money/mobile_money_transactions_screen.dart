import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:intl/intl.dart';

class MobileMoneyTransactionsScreen extends ConsumerStatefulWidget {
  final String userId;

  const MobileMoneyTransactionsScreen({super.key, required this.userId});

  @override
  ConsumerState<MobileMoneyTransactionsScreen> createState() =>
      _MobileMoneyTransactionsScreenState();
}

class _MobileMoneyTransactionsScreenState
    extends ConsumerState<MobileMoneyTransactionsScreen> {
  bool _showOnlyUnimported = true;

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(
      mobileMoneyTransactionsProvider((
        userId: widget.userId,
        accountId: null,
        imported: _showOnlyUnimported ? false : null,
      )),
    );

    final defaultAccountAsync = ref.watch(
      defaultAccountProvider(widget.userId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions Mobile Money'),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _showOnlyUnimported ? Icons.filter_list : Icons.filter_list_off,
            ),
            onPressed: () {
              setState(() => _showOnlyUnimported = !_showOnlyUnimported);
            },
            tooltip: _showOnlyUnimported
                ? 'Afficher toutes'
                : 'Afficher non importées',
          ),
        ],
      ),
      body: transactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
        data: (transactions) {
          if (transactions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _showOnlyUnimported
                          ? 'Aucune transaction en attente'
                          : 'Aucune transaction',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              if (_showOnlyUnimported)
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.orange[50],
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${transactions.length} transaction(s) en attente d\'import',
                          style: TextStyle(
                            color: Colors.orange[900],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      defaultAccountAsync.when(
                        loading: () => const SizedBox.shrink(),
                        error: (error, stackTrace) => const SizedBox.shrink(),
                        data: (defaultAccount) {
                          if (defaultAccount == null) {
                            return const SizedBox.shrink();
                          }
                          return TextButton(
                            onPressed: () async {
                              final notifier = ref.read(
                                mobileMoneyNotifierProvider.notifier,
                              );
                              final count = await notifier.importAllPending(
                                userId: widget.userId,
                                accountId: defaultAccount.id,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '$count transaction(s) importée(s)',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            },
                            child: const Text('Tout importer'),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final transaction = transactions[index];
                    return _buildTransactionCard(
                      context,
                      transaction,
                      defaultAccountAsync,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    MobileMoneyTransaction transaction,
    AsyncValue defaultAccountAsync,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final currencyFormat = NumberFormat.currency(symbol: transaction.currency);
    final brandColor = Color(
      int.parse(transaction.provider.brandColor.replaceFirst('#', '0xFF')),
    );

    final isIncome =
        transaction.type == MobileMoneyTransactionType.deposit ||
        transaction.type == MobileMoneyTransactionType.refund;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: brandColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getTransactionIcon(transaction.type),
                    color: brandColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.description,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        transaction.provider.displayName,
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'}${currencyFormat.format(transaction.amount)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isIncome ? Colors.green : Colors.red,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(
                          transaction.status,
                        ).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _getStatusText(transaction.status),
                        style: TextStyle(
                          fontSize: 10,
                          color: _getStatusColor(transaction.status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  dateFormat.format(transaction.transactionDate),
                  style: TextStyle(color: Colors.grey[700], fontSize: 12),
                ),
                if (transaction.counterparty != null) ...[
                  const SizedBox(width: 16),
                  Icon(Icons.person, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      transaction.counterparty!,
                      style: TextStyle(color: Colors.grey[700], fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            if (!transaction.imported) ...[
              const SizedBox(height: 12),
              defaultAccountAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (error, stackTrace) =>
                    const Center(child: Text('Erreur de chargement')),
                data: (defaultAccount) {
                  if (defaultAccount == null) return const SizedBox.shrink();
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final notifier = ref.read(
                          mobileMoneyNotifierProvider.notifier,
                        );
                        await notifier.importTransaction(
                          transaction: transaction,
                          accountId: defaultAccount.id,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Transaction importée'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('Importer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  );
                },
              ),
            ] else ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: Colors.green[700]),
                  const SizedBox(width: 6),
                  Text(
                    'Importée',
                    style: TextStyle(
                      color: Colors.green[700],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _getTransactionIcon(MobileMoneyTransactionType type) {
    switch (type) {
      case MobileMoneyTransactionType.deposit:
        return Icons.arrow_downward;
      case MobileMoneyTransactionType.withdrawal:
        return Icons.arrow_upward;
      case MobileMoneyTransactionType.transfer:
        return Icons.swap_horiz;
      case MobileMoneyTransactionType.payment:
        return Icons.shopping_cart;
      case MobileMoneyTransactionType.refund:
        return Icons.replay;
      case MobileMoneyTransactionType.fee:
        return Icons.receipt;
    }
  }

  String _getStatusText(MobileMoneyTransactionStatus status) {
    switch (status) {
      case MobileMoneyTransactionStatus.pending:
        return 'En attente';
      case MobileMoneyTransactionStatus.completed:
        return 'Complété';
      case MobileMoneyTransactionStatus.failed:
        return 'Échoué';
      case MobileMoneyTransactionStatus.cancelled:
        return 'Annulé';
    }
  }

  Color _getStatusColor(MobileMoneyTransactionStatus status) {
    switch (status) {
      case MobileMoneyTransactionStatus.pending:
        return Colors.orange;
      case MobileMoneyTransactionStatus.completed:
        return Colors.green;
      case MobileMoneyTransactionStatus.failed:
        return Colors.red;
      case MobileMoneyTransactionStatus.cancelled:
        return Colors.grey;
    }
  }
}
