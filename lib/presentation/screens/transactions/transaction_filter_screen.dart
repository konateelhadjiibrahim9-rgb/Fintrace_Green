import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/presentation/widgets/transaction_filter_widget.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';

class TransactionFilterScreen extends ConsumerStatefulWidget {
  final Function(TransactionFilter) onFilterApplied;

  const TransactionFilterScreen({super.key, required this.onFilterApplied});

  @override
  ConsumerState<TransactionFilterScreen> createState() =>
      _TransactionFilterScreenState();
}

class _TransactionFilterScreenState
    extends ConsumerState<TransactionFilterScreen> {
  late TransactionFilter _selectedFilter;

  @override
  void initState() {
    super.initState();
    _selectedFilter = TransactionFilter();
  }

  void _applyAndClose() {
    widget.onFilterApplied(_selectedFilter);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);
    final userId = authState.maybeWhen(
      data: (user) => user?.uid,
      orElse: () => null,
    );

    if (userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final accountsAsync = ref.watch(accountsProvider(userId));
    final defaultAccountAsync = ref.watch(defaultAccountProvider(userId));

    return Scaffold(
      appBar: AppBar(title: const Text('Filtres avancés'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Compte',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            accountsAsync.when(
              loading: () => const SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => const SizedBox.shrink(),
              data: (accounts) {
                return defaultAccountAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (error2, stackTrace2) => const SizedBox.shrink(),
                  data: (defaultAccount) {
                    final items = <DropdownMenuItem<String?>>[
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Tous les comptes'),
                      ),
                      ...accounts.map(
                        (a) =>
                            DropdownMenuItem(value: a.id, child: Text(a.name)),
                      ),
                    ];

                    final selected = _selectedFilter.accountId;

                    return DropdownButtonFormField<String?>(
                      value: selected,
                      items: items,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _selectedFilter = _selectedFilter.copyWith(
                            accountId: value,
                          );
                        });
                      },
                      hint: Text(defaultAccount?.name ?? 'Tous les comptes'),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24),
            TransactionFilterWidget(
              showFullScreen: true,
              initialFilter: _selectedFilter,
              onFilterApplied: (filter) {
                _selectedFilter = filter;
                _applyAndClose();
              },
              onReset: () {
                setState(() {
                  _selectedFilter = TransactionFilter();
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}
