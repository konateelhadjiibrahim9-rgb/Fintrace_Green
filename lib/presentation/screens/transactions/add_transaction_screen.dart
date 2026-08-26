import 'package:flutter/material.dart';
import '../../../core/utils/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fin_trace/core/constants/app_colors.dart';

import 'package:fin_trace/core/utils/app_validator.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart'
    as mm_provider;
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/sync_provider.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/data/repositories/mobile_money_account_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_transaction_repository.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final TransactionModel? transaction;
  final String? initialAccountId;

  const AddTransactionScreen({
    super.key,
    this.transaction,
    this.initialAccountId,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  late final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _amountController;

  late TransactionType _selectedType =
      widget.transaction?.type ?? TransactionType.income;
  late String _selectedCategory = widget.transaction?.category ?? 'Salaire';
  late DateTime _selectedDate =
      widget.transaction?.date.toDate() ?? DateTime.now();

  String? _selectedAccountId;
  String? _selectedToAccountId;
  String _selectedAccountType =
      'bank'; // 'bank' ou 'mobile_money' - initialisé par défaut

  final List<String> _categories = [
    'Nourriture',
    'Transport',
    'Divertissement',
    'Services',
    'Santé',
    'Shopping',
    'Autre',
  ];

  final List<String> _incomeSources = [
    'Salaire',
    'Freelance',
    'Business',
    'Investissement',
    'Cadeau',
    'Remboursement',
    'Solde initial',
    'Autre',
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.transaction?.title);
    _descriptionController = TextEditingController(
      text: widget.transaction?.description,
    );
    _amountController = TextEditingController(
      text: widget.transaction?.amount.toString(),
    );
    _selectedAccountId =
        widget.transaction?.accountId ?? widget.initialAccountId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authState = ref.read(firebaseAuthProvider);
    final user = authState.maybeWhen(data: (user) => user, orElse: () => null);

    if (user == null) {
      AppSnackbar.showError(context, 'Utilisateur non authentifié');
      return;
    }

    final accountId = _selectedAccountId;
    if (accountId == null || accountId.trim().isEmpty) {
      AppSnackbar.showError(context, 'Veuillez sélectionner un compte');
      return;
    }

    final toAccountId = _selectedType == TransactionType.transfer
        ? _selectedToAccountId
        : null;
    if (_selectedType == TransactionType.transfer) {
      if (toAccountId == null || toAccountId.trim().isEmpty) {
        AppSnackbar.showError(
          context,
          'Veuillez sélectionner le compte de destination',
        );
        return;
      }
      if (toAccountId == accountId) {
        AppSnackbar.showError(
          context,
          'Le compte source et destination doivent être différents',
        );
        return;
      }
    }

    try {
      if (_selectedAccountType == 'mobile_money') {
        // Utiliser le repository Mobile Money directement
        final mmRepository = MobileMoneyAccountRepository();
        final mmAccounts = await mmRepository.getAccounts(user.uid);
        final mmAccount = mmAccounts.firstWhere(
          (a) => a.id == accountId,
          orElse: () => throw Exception('Compte Mobile Money non trouvé'),
        );

        // Créer une transaction Mobile Money
        final transaction = MobileMoneyTransaction(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          userId: user.uid,
          mobileMoneyAccountId: accountId,
          provider: mmAccount.provider,
          externalId: DateTime.now().millisecondsSinceEpoch.toString(),
          type: _convertTransactionTypeToMobileMoney(_selectedType),
          status: MobileMoneyTransactionStatus.completed,
          amount: double.parse(_amountController.text),
          currency: 'FCFA',
          description: _descriptionController.text,
          transactionDate: _selectedDate,
          imported: false,
          createdAt: DateTime.now(),
        );

        final mmTransactionRepository = MobileMoneyTransactionRepository();
        await mmTransactionRepository.createTransaction(transaction);

        // Mettre à jour le solde
        AppLogger.info(
          '💰 Mise à jour solde - Solde actuel: ${mmAccount.currentBalance}',
        );
        AppLogger.info(
          '💰 Type transaction: $_selectedType, Montant: ${double.parse(_amountController.text)}',
        );

        final newBalance = _calculateNewBalance(
          mmAccount.currentBalance,
          _selectedType,
          double.parse(_amountController.text),
        );

        AppLogger.info('💰 Nouveau solde calculé: $newBalance');

        await mmRepository.updateAccount(
          mmAccount.copyWith(currentBalance: newBalance),
        );

        AppLogger.info('✅ Solde mis à jour dans Firestore');

        // Forcer le rafraîchissement du StreamProvider Mobile Money
        ref.invalidate(mobileMoneyAccountsProvider(user.uid));
        AppLogger.info('🔄 Provider Mobile Money rafraîchi');

        // Rafraîchir le solde total unifié
        ref.invalidate(unifiedTotalBalanceProvider(user.uid));
        AppLogger.info('🔄 Solde total unifié rafraîchi');
      } else {
        // Utiliser le repository directement pour les transactions bancaires
        final repository = ref.read(firebaseTransactionRepositoryProvider);

        final transaction = TransactionModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          userId: user.uid,
          accountId: accountId,
          toAccountId: toAccountId,
          title: _titleController.text,
          description: _descriptionController.text,
          amount: double.parse(_amountController.text),
          type: _selectedType,
          category: _selectedCategory,
          currency: 'XOF',
          date: Timestamp.fromDate(_selectedDate),
          createdAt: Timestamp.now(),
        );

        final connectivity = await Connectivity().checkConnectivity();
        if (connectivity == ConnectivityResult.none) {
          await ref.read(syncProvider.notifier).addToSyncQueue(transaction);
          AppSnackbar.showSuccess(
            context,
            'Pas de connexion. Transaction mise en file d\'attente hors ligne.',
          );
        } else {
          try {
            await repository.createTransaction(
              userId: user.uid,
              accountId: accountId,
              toAccountId: toAccountId,
              title: _titleController.text,
              description: _descriptionController.text,
              amount: double.parse(_amountController.text),
              type: _selectedType,
              category: _selectedCategory,
              date: _selectedDate,
            );
          } catch (e) {
            await ref.read(syncProvider.notifier).addToSyncQueue(transaction);
            AppSnackbar.showSuccess(
              context,
              'Transaction enregistrée hors ligne et sera synchronisée dès que possible.',
            );
          }
        }
      }

      ref.read(transactionRefreshProvider.notifier).refresh();

      // Rafraîchir le solde total unifié pour les transactions bancaires aussi
      final currentUser = ref.read(firebaseAuthProvider).value;
      if (currentUser != null) {
        ref.invalidate(unifiedTotalBalanceProvider(currentUser.uid));
        AppLogger.info(
          '🔄 Solde total unifié rafraîchi (transaction bancaire)',
        );
      }

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Transaction créée! ✅');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur: ${e.toString()}');
      }
      return;
    }

    if (mounted) {
      context.pop();
    }
  }

  // Méthodes utilitaires pour Mobile Money
  MobileMoneyTransactionType _convertTransactionTypeToMobileMoney(
    TransactionType type,
  ) {
    switch (type) {
      case TransactionType.income:
        return MobileMoneyTransactionType.deposit;
      case TransactionType.expense:
        return MobileMoneyTransactionType.payment;
      case TransactionType.transfer:
        return MobileMoneyTransactionType.transfer;
    }
  }

  double _calculateNewBalance(
    double currentBalance,
    TransactionType type,
    double amount,
  ) {
    switch (type) {
      case TransactionType.income:
        return currentBalance + amount;
      case TransactionType.expense:
      case TransactionType.transfer:
        return currentBalance - amount;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    // Pre-select default account only on initial load (not on rebuilds)
    // and only if user hasn't manually selected an account type
    authState.whenData((user) {
      if (user == null) return;
      // Only auto-select if no account is selected AND we haven't initialized yet
      if ((_selectedAccountId == null || _selectedAccountId!.trim().isEmpty) &&
          _selectedAccountType == 'bank' && // Only if still at default
          widget.initialAccountId == null && // Not editing existing transaction
          widget.transaction == null) {
        final defaultAccountAsync = ref.read(defaultAccountProvider(user.uid));
        defaultAccountAsync.whenData((acc) {
          if (acc != null && mounted) {
            setState(() {
              _selectedAccountId = acc.id;
              // Keep _selectedAccountType as 'bank' for bank accounts
              _selectedAccountType = 'bank';
            });
          }
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.transaction != null
              ? 'Modifier transaction'
              : 'Ajouter une transaction',
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type de transaction
              Text(
                'Type de transaction',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Revenu'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Dépense'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment(
                    value: TransactionType.transfer,
                    label: Text('Transfert'),
                    icon: Icon(Icons.swap_horiz),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (Set<TransactionType> selection) {
                  setState(() {
                    _selectedType = selection.first;
                    _selectedCategory = _selectedType == TransactionType.income
                        ? 'Salaire'
                        : 'Nourriture';
                  });
                },
              ),
              const SizedBox(height: 24),

              // Type de compte (Banque ou Mobile Money)
              Text(
                'Type de compte',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'bank',
                    label: Text('Banque'),
                    icon: Icon(Icons.account_balance),
                  ),
                  ButtonSegment(
                    value: 'mobile_money',
                    label: Text('Mobile Money'),
                    icon: Icon(Icons.phone_android),
                  ),
                ],
                selected: {_selectedAccountType},
                onSelectionChanged: (Set<String> selection) {
                  setState(() {
                    _selectedAccountType = selection.first;
                    _selectedAccountId = null; // Reset account selection
                  });
                },
              ),
              const SizedBox(height: 24),

              // Sélection du compte source
              Text(
                'Compte source',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _buildAccountSelector(authState, isSource: true),
              const SizedBox(height: 24),

              // Compte destination (transfert)
              if (_selectedType == TransactionType.transfer) ...[
                Text(
                  'Compte de destination',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                _buildAccountSelector(authState, isSource: false),
                const SizedBox(height: 24),
              ],

              // Montant
              Text(
                'Montant (FCFA)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  prefixText: 'FCFA ',
                  hintText: '0.00',
                  border: OutlineInputBorder(),
                ),
                validator: AppValidator.validateAmount,
              ),
              const SizedBox(height: 24),

              // Catégorie
              Text('Catégorie', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items:
                    (_selectedType == TransactionType.income
                            ? _incomeSources
                            : _categories)
                        .map(
                          (cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedCategory = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),

              // Description
              Text(
                'Description',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  hintText: 'Description (optionnelle)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // Date
              Text('Date', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  'Date: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() {
                      _selectedDate = date;
                    });
                  }
                },
              ),
              const SizedBox(height: 32),

              // Bouton de soumission
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    widget.transaction != null
                        ? 'Mettre à jour la transaction'
                        : 'Ajouter la transaction',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountSelector(AsyncValue authState, {required bool isSource}) {
    return authState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Text('Erreur: $e'),
      data: (user) {
        if (user == null) {
          // Utilisateur non connecté - afficher un bouton de connexion
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              border: Border.all(color: Colors.red.shade200),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Icon(Icons.login, color: Colors.red.shade700, size: 48),
                const SizedBox(height: 8),
                Text(
                  'Connexion requise',
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Connectez-vous pour utiliser les comptes Mobile Money',
                  style: TextStyle(color: Colors.red.shade600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    // Connexion rapide pour les tests
                    try {
                      AppLogger.info('🔐 Tentative de connexion rapide...');
                      // Importer le service d'authentification
                      final auth = ref.read(firebaseAuthProvider);
                      if (auth.value == null) {
                        // Rediriger vers login ou créer un utilisateur de test
                        context.push('/login');
                      } else {
                        AppSnackbar.showInfo(context, 'Déjà connecté! ✅');
                      }
                    } catch (e) {
                      AppLogger.info('❌ Erreur connexion: $e');
                      AppSnackbar.showError(context, 'Erreur: ${e.toString()}');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Connexion rapide'),
                ),
              ],
            ),
          );
        }

        if (_selectedAccountType == 'mobile_money') {
          // Afficher les comptes Mobile Money
          final mmAccountsAsync = ref.watch(
            mobileMoneyAccountsProvider(user.uid),
          );
          return mmAccountsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Text('Erreur Mobile Money: $e'),
            data: (mmAccounts) {
              AppLogger.info(
                '📊 StreamProvider reçu ${mmAccounts.length} comptes MM',
              );
              if (mmAccounts.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.phone_android,
                        color: Colors.orange.shade700,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Aucun compte Mobile Money',
                        style: TextStyle(
                          color: Colors.orange.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ajoutez un compte Orange Money, MTN ou Wave',
                        style: TextStyle(color: Colors.orange.shade600),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                // Créer des comptes Mobile Money de test - méthode avec modèle
                                try {
                                  AppLogger.info(
                                    '🔄 Début création compte Mobile Money...',
                                  );
                                  final firestore = FirebaseFirestore.instance;
                                  final now = DateTime.now();

                                  // Récupérer l'utilisateur connecté
                                  final authState = ref.read(
                                    firebaseAuthProvider,
                                  );
                                  final currentUser = authState.maybeWhen(
                                    data: (user) => user,
                                    orElse: () => null,
                                  );

                                  if (currentUser == null) {
                                    AppSnackbar.showError(
                                      context,
                                      'Utilisateur non connecté',
                                    );
                                    return;
                                  }

                                  final userId = currentUser.uid;

                                  AppLogger.info(
                                    '📝 Création modèle MobileMoneyAccount pour userId: $userId',
                                  );

                                  // Utiliser directement le modèle MobileMoneyAccount
                                  final mobileMoneyAccount = MobileMoneyAccount(
                                    id: '', // Sera généré par Firestore
                                    userId: userId,
                                    provider: mm_provider
                                        .MobileMoneyProvider
                                        .orangeMoney,
                                    phoneNumber: '+2250789654123',
                                    accountName: 'Orange Money Test',
                                    isActive: true,
                                    createdAt: now,
                                    updatedAt: now,
                                    currentBalance: 50000.0,
                                    currency: 'XOF',
                                    isDefault: true,
                                    color: '#FF7900',
                                    icon: '🟠',
                                  );

                                  AppLogger.info(
                                    '💾 Écriture dans Firestore avec modèle...',
                                  );
                                  final docRef = firestore
                                      .collection('users')
                                      .doc(userId)
                                      .collection('mobileMoneyAccounts')
                                      .doc();

                                  final accountWithId = mobileMoneyAccount
                                      .copyWith(id: docRef.id);
                                  await docRef.set(accountWithId.toJson());
                                  AppLogger.info(
                                    '✅ Données écrites avec ID: ${docRef.id}',
                                  );

                                  // Forcer le rafraîchissement du StreamProvider
                                  AppLogger.info(
                                    '🔄 Invalidation du provider...',
                                  );
                                  ref.invalidate(
                                    mobileMoneyAccountsProvider(
                                      currentUser.uid,
                                    ),
                                  );

                                  // Attendre un peu pour la synchronisation
                                  await Future.delayed(
                                    const Duration(milliseconds: 1000),
                                  );

                                  AppLogger.info(
                                    '🎉 Création compte terminée!',
                                  );
                                  if (mounted) {
                                    AppSnackbar.showSuccess(
                                      context,
                                      'Compte de test créé! 📱',
                                    );
                                  }
                                } catch (e) {
                                  AppLogger.info(
                                    '❌ Erreur création compte: $e',
                                  );
                                  if (mounted) {
                                    AppSnackbar.showError(
                                      context,
                                      'Erreur: ${e.toString()}',
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange.shade600,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Créer un compte de test'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                // Forcer le rafraîchissement manuel
                                AppLogger.info(
                                  '🔄 Rafraîchissement manuel du provider...',
                                );

                                // Récupérer l'utilisateur connecté
                                final authState = ref.read(
                                  firebaseAuthProvider,
                                );
                                final currentUser = authState.maybeWhen(
                                  data: (user) => user,
                                  orElse: () => null,
                                );

                                if (currentUser != null) {
                                  ref.invalidate(
                                    mobileMoneyAccountsProvider(
                                      currentUser.uid,
                                    ),
                                  );
                                  if (mounted) {
                                    AppSnackbar.showInfo(
                                      context,
                                      'Rafraîchissement forcé! 🔄',
                                    );
                                  }
                                } else {
                                  if (mounted) {
                                    AppSnackbar.showError(
                                      context,
                                      'Utilisateur non connecté',
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade600,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Rafraîchir'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              final selectedId = isSource
                  ? _selectedAccountId
                  : _selectedToAccountId;
              final availableAccounts = isSource
                  ? mmAccounts
                  : mmAccounts
                        .where((a) => a.id != _selectedAccountId)
                        .toList();

              if (!isSource && availableAccounts.isEmpty) {
                return const Text(
                  'Ajoutez au moins 2 comptes Mobile Money pour faire un transfert',
                  style: TextStyle(color: Colors.orange),
                );
              }

              return DropdownButtonFormField<String>(
                value: selectedId,
                decoration: InputDecoration(
                  labelText: isSource
                      ? 'Compte Mobile Money source'
                      : 'Compte Mobile Money destination',
                  hintText: 'Sélectionnez un compte',
                  border: const OutlineInputBorder(),
                  prefixIcon: Icon(
                    Icons.phone_android,
                    color: Colors.orange.shade600,
                  ),
                ),
                items: availableAccounts
                    .map(
                      (mmAccount) => DropdownMenuItem(
                        value: mmAccount.id,
                        child: SizedBox(
                          width: 280,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: _getProviderColor(
                                    mmAccount.provider.code,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Center(
                                  child: Text(
                                    _getProviderIcon(mmAccount.provider.code),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 140,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      mmAccount.provider.displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      mmAccount.phoneNumber,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${mmAccount.currentBalance.toStringAsFixed(0)} F',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      if (isSource) {
                        _selectedAccountId = value;
                        if (_selectedToAccountId == value) {
                          _selectedToAccountId = null;
                        }
                      } else {
                        _selectedToAccountId = value;
                      }
                    });
                  }
                },
              );
            },
          );
        } else {
          // Afficher les comptes bancaires
          final accountsAsync = ref.watch(accountsProvider(user.uid));
          return accountsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Text('Erreur: $e'),
            data: (accounts) {
              if (accounts.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    border: Border.all(color: Colors.blue.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.account_balance,
                        color: Colors.blue.shade700,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Aucun compte bancaire',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ajoutez un compte bancaire pour commencer',
                        style: TextStyle(color: Colors.blue.shade600),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          // Naviguer vers l'écran d'ajout de compte
                          context.push('/accounts/add');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Ajouter un compte bancaire'),
                      ),
                    ],
                  ),
                );
              }

              final selectedId = isSource
                  ? _selectedAccountId
                  : _selectedToAccountId;
              final availableAccounts = isSource
                  ? accounts
                  : accounts.where((a) => a.id != _selectedAccountId).toList();

              if (!isSource && availableAccounts.isEmpty) {
                return const Text(
                  'Créez au moins 2 comptes pour faire un transfert',
                  style: TextStyle(color: Colors.blue),
                );
              }

              return DropdownButtonFormField<String>(
                value: selectedId,
                decoration: InputDecoration(
                  labelText: isSource
                      ? 'Compte bancaire source'
                      : 'Compte bancaire destination',
                  hintText: 'Sélectionnez un compte',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(
                    Icons.account_balance,
                    color: Colors.blue,
                  ),
                ),
                items: availableAccounts
                    .map(
                      (account) => DropdownMenuItem(
                        value: account.id,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Color(
                                    int.parse(
                                      account.color.replaceFirst('#', '0xFF'),
                                    ),
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Center(
                                  child: Text(
                                    account.icon,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                fit: FlexFit.loose,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      account.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (account.bankName != null)
                                      Text(
                                        account.bankName!,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${account.currentBalance.toStringAsFixed(0)} FCFA',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      if (isSource) {
                        _selectedAccountId = value;
                        if (_selectedToAccountId == value) {
                          _selectedToAccountId = null;
                        }
                      } else {
                        _selectedToAccountId = value;
                      }
                    });
                  }
                },
              );
            },
          );
        }
      },
    );
  }

  String _getProviderIcon(String providerCode) {
    switch (providerCode.toLowerCase()) {
      case 'orange':
        return '🟠';
      case 'mtn':
        return '🟡';
      case 'moov':
        return '🟢';
      case 'wave':
        return '🌊';
      default:
        return '📱';
    }
  }

  Color _getProviderColor(String providerCode) {
    switch (providerCode.toLowerCase()) {
      case 'orange':
        return Colors.orange;
      case 'mtn':
        return Colors.yellow.shade700;
      case 'moov':
        return Colors.green;
      case 'wave':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
