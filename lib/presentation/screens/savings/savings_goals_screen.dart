// TODO: migrate after material_ui is declared and resolved for this app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:fin_trace/presentation/providers/savings_goal_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/data/models/savings_goal_model.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/core/utils/user_facing_error.dart';
import 'package:fin_trace/presentation/widgets/savings_allocation_summary.dart';

class SavingsGoalsScreen extends ConsumerStatefulWidget {
  const SavingsGoalsScreen({super.key});

  @override
  ConsumerState<SavingsGoalsScreen> createState() => _SavingsGoalsScreenState();
}

class _SavingsGoalsScreenState extends ConsumerState<SavingsGoalsScreen> {
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Objectifs d\'épargne'),
        centerTitle: true,
        elevation: 0,
      ),
      body: authState.when(
        data: (user) {
          if (user == null) return const Center(child: Text('Non connecté'));

          final goalsAsyncValue = ref.watch(savingsGoalsProvider(user.uid));

          return goalsAsyncValue.when(
            data: (goals) {
              if (goals.isEmpty) {
                return _buildEmptyState(context);
              }

              final activeGoals = goals.where((g) => !g.isCompleted).toList();
              final completedGoals = goals.where((g) => g.isCompleted).toList();

              return ListView(
                children: [
                  SavingsAllocationSummary(
                    amount: calculateAllocatedSavings(goals),
                  ),
                  if (activeGoals.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'En cours',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    ...activeGoals.map(
                      (goal) => _buildGoalCard(context, goal, user.uid),
                    ),
                  ],
                  if (completedGoals.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Complétés',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    ...completedGoals.map(
                      (goal) => _buildGoalCard(context, goal, user.uid),
                    ),
                  ],
                ],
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
        heroTag: 'savings_fab',
        onPressed: () => _showAddGoalDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.savings, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Pas d\'objectifs',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Créez un objectif pour commencer',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(
    BuildContext context,
    SavingsGoalModel goal,
    String userId,
  ) {
    final progress = goal.progressPercentage;
    final daysLeft = goal.timeRemaining.inDays;
    final remaining = goal.targetAmount - goal.currentAmount;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Color(
                      int.parse(goal.color.replaceFirst('#', '0xFF')),
                    ).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      goal.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (goal.description.isNotEmpty)
                        Text(
                          goal.description,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (!goal.isCompleted && remaining > 0)
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Colors.green),
                    tooltip: 'Contribuer',
                    onPressed: () =>
                        _showContributeDialog(context, goal, userId),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress / 100,
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(
                  Color(int.parse(goal.color.replaceFirst('#', '0xFF'))),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${goal.currentAmount.toStringAsFixed(0)} / ${goal.targetAmount.toStringAsFixed(0)} FCFA',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: progress >= 100 ? Colors.green : Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${progress.toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  daysLeft > 0 ? '$daysLeft jours restants' : 'Délai dépassé',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: daysLeft > 0 ? Colors.blue : Colors.red,
                  ),
                ),
                if (remaining > 0)
                  Text(
                    'Reste: ${remaining.toStringAsFixed(0)} FCFA',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showContributeDialog(
    BuildContext context,
    SavingsGoalModel goal,
    String userId,
  ) {
    showDialog(
      context: context,
      builder: (context) => _ContributeDialog(
        goal: goal,
        userId: userId,
        onContribute: (amount, sourceAccountId, contributionId) async {
          try {
            final bankAccounts =
                ref.read(accountsProvider(userId)).value ??
                const <AccountModel>[];
            final mobileMoneyAccounts =
                ref.read(mobileMoneyAccountsProvider(userId)).value ??
                const <MobileMoneyAccount>[];
            final sourceType =
                bankAccounts.any((account) => account.id == sourceAccountId)
                ? SavingsGoalSourceAccountType.bank
                : mobileMoneyAccounts.any(
                    (account) => account.id == sourceAccountId,
                  )
                ? SavingsGoalSourceAccountType.mobileMoney
                : null;
            if (sourceType == null) {
              throw StateError('Compte source non trouvé');
            }

            await ref
                .read(savingsGoalNotifierProvider.notifier)
                .contribute(
                  userId: userId,
                  goalId: goal.id,
                  sourceAccountId: sourceAccountId,
                  sourceType: sourceType,
                  amount: amount,
                  contributionId: contributionId,
                );

            // Rafraîchir les providers pour mettre à jour les soldes affichés
            ref.invalidate(unifiedTotalBalanceProvider(userId));
            ref.invalidate(accountsProvider(userId));
            ref.invalidate(mobileMoneyAccountsProvider(userId));

            if (context.mounted) {
              AppSnackbar.showSuccess(
                context,
                '✅ ${amount.toStringAsFixed(0)} FCFA ajoutés à "${goal.name}"',
              );
              Navigator.pop(context);
            }
          } catch (e) {
            if (context.mounted) {
              AppSnackbar.showError(context, userFacingErrorMessage(e));
            }
          }
        },
      ),
    );
  }

  void _showAddGoalDialog(BuildContext context) {
    final authState = ref.read(firebaseAuthProvider);
    authState.whenData((user) {
      if (user != null) {
        showDialog(
          context: context,
          builder: (context) => _AddGoalDialog(
            userId: user.uid,
            onGoalCreated: (goal) async {
              await ref.read(savingsGoalNotifierProvider.notifier).create(goal);
              if (context.mounted) {
                AppSnackbar.showSuccess(context, 'Objectif créé');
              }
            },
          ),
        );
      }
    });
  }
}

class _AddGoalDialog extends ConsumerStatefulWidget {
  final String userId;
  final Future<void> Function(SavingsGoalModel) onGoalCreated;

  const _AddGoalDialog({required this.userId, required this.onGoalCreated});

  @override
  ConsumerState<_AddGoalDialog> createState() => _AddGoalDialogState();
}

class _AddGoalDialogState extends ConsumerState<_AddGoalDialog> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _amountController;
  DateTime _deadline = DateTime.now().add(const Duration(days: 30));
  final List<String> _selectedAccountIds = [];
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider(widget.userId));
    final mmAccountsAsync = ref.watch(
      mobileMoneyAccountsProvider(widget.userId),
    );

    return AlertDialog(
      title: const Text('Nouvel objectif'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'Nom de l\'objectif',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                hintText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                hintText: 'Montant cible (FCFA)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.monetization_on),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Échéance'),
              subtitle: Text(_deadline.toString().split(' ')[0]),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _deadline,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() => _deadline = picked);
                }
              },
            ),
            const SizedBox(height: 16),
            const Text(
              'Comptes sources pour les contributions:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text(
              'Sélectionnez un ou plusieurs comptes',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            // Comptes bancaires
            accountsAsync.when(
              data: (accounts) {
                if (accounts.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Comptes bancaires:',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    ...accounts.map(
                      (account) => CheckboxListTile(
                        title: Text(account.name),
                        subtitle: Text(
                          '${account.currentBalance.toStringAsFixed(0)} FCFA',
                        ),
                        value: _selectedAccountIds.contains(account.id),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedAccountIds.add(account.id);
                            } else {
                              _selectedAccountIds.remove(account.id);
                            }
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => const SizedBox.shrink(),
            ),
            // Comptes Mobile Money
            mmAccountsAsync.when(
              data: (accounts) {
                if (accounts.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Comptes Mobile Money:',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    ...accounts.map(
                      (account) => CheckboxListTile(
                        title: Text(account.accountName),
                        subtitle: Text(
                          '${account.currentBalance.toStringAsFixed(0)} FCFA',
                        ),
                        value: _selectedAccountIds.contains(account.id),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedAccountIds.add(account.id);
                            } else {
                              _selectedAccountIds.remove(account.id);
                            }
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (e, st) => const SizedBox.shrink(),
            ),
            if (_selectedAccountIds.isEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aucun compte source sélectionné. Vous devrez utiliser le compte par défaut.',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ),
                  ],
                ),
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
          onPressed: _isCreating
              ? null
              : () async {
                  final name = _nameController.text.trim();
                  final targetAmount = double.tryParse(_amountController.text);
                  if (name.isEmpty ||
                      targetAmount == null ||
                      !targetAmount.isFinite ||
                      targetAmount <= 0) {
                    AppSnackbar.showError(
                      context,
                      'Saisissez un nom et un montant cible valide supérieur à zéro.',
                    );
                    return;
                  }

                  final now = DateTime.now();
                  final goal = SavingsGoalModel(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    userId: widget.userId,
                    name: name,
                    description: _descriptionController.text,
                    targetAmount: targetAmount,
                    currentAmount: 0,
                    deadline: _deadline,
                    icon: '🎯',
                    color: '#FF6B6B',
                    isCompleted: false,
                    createdAt: now,
                    updatedAt: now,
                    sourceAccountIds: _selectedAccountIds,
                  );
                  setState(() => _isCreating = true);
                  try {
                    await widget.onGoalCreated(goal);
                    if (context.mounted) Navigator.pop(context);
                  } catch (error) {
                    if (context.mounted) {
                      AppSnackbar.showError(
                        context,
                        userFacingErrorMessage(error),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isCreating = false);
                  }
                },
          child: _isCreating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Créer'),
        ),
      ],
    );
  }
}

/// Dialog pour contribuer à un objectif d'épargne
class _ContributeDialog extends ConsumerStatefulWidget {
  final SavingsGoalModel goal;
  final String userId;
  final Function(double amount, String sourceAccountId, String contributionId)
  onContribute;

  const _ContributeDialog({
    required this.goal,
    required this.userId,
    required this.onContribute,
  });

  @override
  ConsumerState<_ContributeDialog> createState() => _ContributeDialogState();
}

class _ContributeDialogState extends ConsumerState<_ContributeDialog> {
  final _amountController = TextEditingController();
  String? _selectedAccountId;
  String? _pendingContributionId;
  String? _pendingContributionFingerprint;
  bool _isValidating = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.goal.targetAmount - widget.goal.currentAmount;
    final accountsAsync = ref.watch(accountsProvider(widget.userId));
    final mmAccountsAsync = ref.watch(
      mobileMoneyAccountsProvider(widget.userId),
    );

    return AlertDialog(
      title: Row(
        children: [
          Text(widget.goal.icon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Contribuer à "${widget.goal.name}"',
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progression: ${widget.goal.currentAmount.toStringAsFixed(0)} / ${widget.goal.targetAmount.toStringAsFixed(0)} FCFA',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Reste à atteindre: ${remaining.toStringAsFixed(0)} FCFA',
                    style: TextStyle(color: Colors.orange.shade700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Compte source:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Comptes bancaires
            accountsAsync.when(
              data: (accounts) {
                final goalSourceIds = widget.goal.sourceAccountIds;
                final filteredAccounts = goalSourceIds.isEmpty
                    ? accounts
                    : accounts
                          .where((a) => goalSourceIds.contains(a.id))
                          .toList();

                if (filteredAccounts.isEmpty && goalSourceIds.isNotEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text(
                      'Aucun compte bancaire disponible parmi les comptes sources définis.',
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  );
                }

                return Column(
                  children: filteredAccounts.map((account) {
                    final isSelected = _selectedAccountId == account.id;
                    final canAfford =
                        (double.tryParse(_amountController.text) ?? 0) <=
                        account.currentBalance;

                    return RadioListTile<String>(
                      title: Row(
                        children: [
                          Expanded(child: Text(account.name)),
                          Text(
                            '${account.currentBalance.toStringAsFixed(0)} F',
                            style: TextStyle(
                              fontSize: 12,
                              color: canAfford ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      subtitle: !canAfford && isSelected
                          ? const Text(
                              'Solde insuffisant',
                              style: TextStyle(color: Colors.red, fontSize: 11),
                            )
                          : null,
                      value: account.id,
                      // ignore: deprecated_member_use
                      groupValue: _selectedAccountId,
                      // ignore: deprecated_member_use
                      onChanged: (value) {
                        setState(() {
                          _selectedAccountId = value;
                        });
                      },
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => const SizedBox.shrink(),
            ),
            // Comptes Mobile Money
            mmAccountsAsync.when(
              data: (accounts) {
                final goalSourceIds = widget.goal.sourceAccountIds;
                final filteredAccounts = goalSourceIds.isEmpty
                    ? accounts
                    : accounts
                          .where((a) => goalSourceIds.contains(a.id))
                          .toList();

                if (filteredAccounts.isEmpty) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (accountsAsync.hasValue &&
                        accountsAsync.value!.isNotEmpty)
                      const Divider(),
                    const Text(
                      'Mobile Money:',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    ...filteredAccounts.map((account) {
                      final isSelected = _selectedAccountId == account.id;
                      final canAfford =
                          (double.tryParse(_amountController.text) ?? 0) <=
                          account.currentBalance;

                      return RadioListTile<String>(
                        title: Row(
                          children: [
                            Expanded(child: Text(account.accountName)),
                            Text(
                              '${account.currentBalance.toStringAsFixed(0)} F',
                              style: TextStyle(
                                fontSize: 12,
                                color: canAfford ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        subtitle: !canAfford && isSelected
                            ? const Text(
                                'Solde insuffisant',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 11,
                                ),
                              )
                            : null,
                        value: account.id,
                        // ignore: deprecated_member_use
                        groupValue: _selectedAccountId,
                        // ignore: deprecated_member_use
                        onChanged: (value) {
                          setState(() {
                            _selectedAccountId = value;
                          });
                        },
                      );
                    }),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (e, st) => const SizedBox.shrink(),
            ),
            if (_selectedAccountId == null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Veuillez sélectionner un compte source',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'Montant à contribuer (FCFA)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.money),
              ),
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}), // Rafraîchir pour validation
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildQuickAmountChip(1000),
                _buildQuickAmountChip(5000),
                _buildQuickAmountChip(10000),
                _buildQuickAmountChip(remaining),
              ],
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
          onPressed: _isValidating || _selectedAccountId == null
              ? null
              : () async {
                  final amount = double.tryParse(_amountController.text) ?? 0;
                  if (amount <= 0) {
                    AppSnackbar.showError(
                      context,
                      'Veuillez entrer un montant valide',
                    );
                    return;
                  }

                  setState(() => _isValidating = true);

                  // Valider que le compte a suffisamment de solde
                  final accountsAsync = ref.read(
                    accountsProvider(widget.userId),
                  );
                  final mmAccountsAsync = ref.read(
                    mobileMoneyAccountsProvider(widget.userId),
                  );

                  double accountBalance = 0;
                  bool accountFound = false;

                  // Chercher dans les comptes bancaires
                  accountsAsync.when(
                    data: (accounts) {
                      try {
                        final account = accounts.firstWhere(
                          (a) => a.id == _selectedAccountId,
                        );
                        accountBalance = account.currentBalance;
                        accountFound = true;
                      } catch (e) {
                        // Compte non trouvé dans les comptes bancaires
                      }
                    },
                    loading: () {},
                    error: (e, st) {},
                  );

                  // Si non trouvé, chercher dans les comptes Mobile Money
                  if (!accountFound) {
                    mmAccountsAsync.when(
                      data: (accounts) {
                        try {
                          final account = accounts.firstWhere(
                            (a) => a.id == _selectedAccountId,
                          );
                          accountBalance = account.currentBalance;
                          accountFound = true;
                        } catch (e) {
                          // Compte non trouvé
                        }
                      },
                      loading: () {},
                      error: (e, st) {},
                    );
                  }

                  if (!accountFound) {
                    setState(() => _isValidating = false);
                    AppSnackbar.showError(context, 'Compte source non trouvé');
                    return;
                  }

                  if (amount > accountBalance) {
                    setState(() => _isValidating = false);
                    AppSnackbar.showError(
                      context,
                      'Solde insuffisant. Disponible: ${accountBalance.toStringAsFixed(0)} FCFA',
                    );
                    return;
                  }

                  final fingerprint =
                      '${_selectedAccountId!}:${amount.toStringAsFixed(2)}';
                  if (_pendingContributionFingerprint != fingerprint) {
                    _pendingContributionFingerprint = fingerprint;
                    _pendingContributionId = const Uuid().v4();
                  }
                  final contributionId = _pendingContributionId!;
                  setState(() => _isValidating = false);
                  widget.onContribute(
                    amount,
                    _selectedAccountId!,
                    contributionId,
                  );
                },
          child: _isValidating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Contribuer'),
        ),
      ],
    );
  }

  Widget _buildQuickAmountChip(double amount) {
    return ActionChip(
      label: Text('${amount.toStringAsFixed(0)} F'),
      onPressed: () {
        setState(() {
          _amountController.text = amount.toStringAsFixed(0);
        });
      },
    );
  }
}
