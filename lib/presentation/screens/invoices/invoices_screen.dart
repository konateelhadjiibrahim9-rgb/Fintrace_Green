import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/presentation/providers/invoice_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/data/models/invoice_model.dart';
import 'package:intl/intl.dart';

class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Factures'),
        centerTitle: true,
        elevation: 0,
      ),
      body: authState.when(
        data: (user) {
          if (user == null) return const Center(child: Text('Non connecté'));

          final invoicesAsyncValue = ref.watch(invoicesProvider(user.uid));
          final overdueAsyncValue = ref.watch(
            overdueInvoicesProvider(user.uid),
          );

          return invoicesAsyncValue.when(
            data: (invoices) {
              return overdueAsyncValue.when(
                data: (overdue) {
                  final pending = invoices
                      .where((i) => i.status == 'PENDING')
                      .toList();

                  return ListView(
                    children: [
                      if (overdue.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              border: Border.all(color: Colors.red),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Factures en retard',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${overdue.length} facture(s)',
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ...overdue.map(
                          (invoice) =>
                              _buildInvoiceCard(context, invoice, user.uid),
                        ),
                      ],
                      if (pending.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'En attente',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        ...pending.map(
                          (invoice) =>
                              _buildInvoiceCard(context, invoice, user.uid),
                        ),
                      ],
                      if (invoices.isEmpty) _buildEmptyState(context),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(child: Text('Erreur: $error')),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('Erreur: $error')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'invoices_fab',
        onPressed: () => _showAddInvoiceDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('Aucune facture', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(
    BuildContext context,
    InvoiceModel invoice,
    String userId,
  ) {
    final statusColor = invoice.status == 'PAID'
        ? Colors.green
        : invoice.isOverdue
        ? Colors.red
        : Colors.orange;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Icon(
              invoice.status == 'PAID' ? Icons.check_circle : Icons.pending,
              color: statusColor,
            ),
          ),
        ),
        title: Text(invoice.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('dd/MM/yyyy').format(invoice.dueDate),
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              '${invoice.amount.toStringAsFixed(2)} FCFA',
              style: TextStyle(fontWeight: FontWeight.bold, color: statusColor),
            ),
          ],
        ),
        trailing: invoice.status == 'PAID'
            ? const Chip(
                label: Text('Payée'),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
              )
            : TextButton(
                onPressed: () => _markAsPaid(context, userId, invoice.id),
                child: const Text('Payer'),
              ),
      ),
    );
  }

  void _markAsPaid(BuildContext context, String userId, String invoiceId) {
    ref
        .read(invoiceNotifierProvider.notifier)
        .markAsPaid(userId, invoiceId, null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Facture marquée comme payée')),
    );
  }

  void _showAddInvoiceDialog(BuildContext context) {
    final authState = ref.read(firebaseAuthProvider);
    authState.whenData((user) {
      if (user != null) {
        showDialog(
          context: context,
          builder: (context) => _AddInvoiceDialog(
            userId: user.uid,
            onInvoiceCreated: (invoice) {
              ref.read(invoiceNotifierProvider.notifier).create(invoice);
              Navigator.pop(context);
            },
          ),
        );
      }
    });
  }
}

class _AddInvoiceDialog extends StatefulWidget {
  final String userId;
  final Function(InvoiceModel) onInvoiceCreated;

  const _AddInvoiceDialog({
    required this.userId,
    required this.onInvoiceCreated,
  });

  @override
  State<_AddInvoiceDialog> createState() => _AddInvoiceDialogState();
}

class _AddInvoiceDialogState extends State<_AddInvoiceDialog> {
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 30));

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouvelle facture'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Titre',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                hintText: 'Montant',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Échéance'),
              subtitle: Text(_dueDate.toString().split(' ')[0]),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _dueDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() => _dueDate = picked);
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            final invoice = InvoiceModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              userId: widget.userId,
              accountId: '',
              title: _titleController.text,
              amount: double.tryParse(_amountController.text) ?? 0,
              category: 'Facture',
              dueDate: _dueDate,
              status: 'PENDING',
              createdAt: DateTime.now(),
            );
            widget.onInvoiceCreated(invoice);
          },
          child: const Text('Créer'),
        ),
      ],
    );
  }
}
