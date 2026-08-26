import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/savings_goal_provider.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

/// Provider pour le service unifié de transactions
final unifiedTransactionServiceProvider = Provider((ref) {
  return UnifiedTransactionService(ref);
});

/// Provider pour le solde total unifié (bancaire + Mobile Money)
final unifiedTotalBalanceProvider = FutureProvider.family<double, String>((
  ref,
  userId,
) async {
  // Écoute le refresh notifier pour forcer recalcul quand un compte est créé
  ref.watch(transactionRefreshProvider);

  final unifiedService = ref.read(unifiedTransactionServiceProvider);
  return await unifiedService.calculateTotalBalance(userId);
});

/// Service unifié pour la gestion des transactions de tous types de comptes
class UnifiedTransactionService {
  final Ref ref;

  UnifiedTransactionService(this.ref);

  /// Récupère toutes les transactions pour un utilisateur (classiques + Mobile Money)
  Future<List<UnifiedTransaction>> getAllTransactions(String userId) async {
    final classicTransactions = await _getClassicTransactions(userId);
    final mobileMoneyTransactions = await _getMobileMoneyTransactions(userId);

    final unifiedTransactions = <UnifiedTransaction>[];

    // Convertir les transactions classiques
    for (final transaction in classicTransactions) {
      unifiedTransactions.add(UnifiedTransaction.fromClassic(transaction));
    }

    // Convertir les transactions Mobile Money
    for (final transaction in mobileMoneyTransactions) {
      unifiedTransactions.add(UnifiedTransaction.fromMobileMoney(transaction));
    }

    // Trier par date
    unifiedTransactions.sort((a, b) => b.date.compareTo(a.date));

    return unifiedTransactions;
  }

  /// Récupère les transactions pour un compte spécifique
  Future<List<UnifiedTransaction>> getAccountTransactions(
    String userId,
    String accountId,
    AccountType accountType,
  ) async {
    switch (accountType) {
      case AccountType.bank:
        final classicTransactions = await _getClassicAccountTransactions(
          userId,
          accountId,
        );
        return classicTransactions
            .map((t) => UnifiedTransaction.fromClassic(t))
            .toList();

      case AccountType.mobileMoney:
        final mobileTransactions = await _getMobileMoneyAccountTransactions(
          userId,
          accountId,
        );
        return mobileTransactions
            .map((t) => UnifiedTransaction.fromMobileMoney(t))
            .toList();
    }
  }

  /// Crée une transaction pour un compte spécifique
  Future<void> createTransaction({
    required String userId,
    required String accountId,
    required AccountType accountType,
    required String title,
    required String description,
    required double amount,
    required TransactionType type,
    required String category,
    required DateTime date,
    MobileMoneyProvider? provider, // Ajout du provider optionnel
  }) async {
    switch (accountType) {
      case AccountType.bank:
        await _createClassicTransaction(
          userId: userId,
          accountId: accountId,
          title: title,
          description: description,
          amount: amount,
          type: type,
          category: category,
          date: date,
        );
        break;

      case AccountType.mobileMoney:
        await _createMobileMoneyTransaction(
          userId: userId,
          accountId: accountId,
          title: title,
          description: description,
          amount: amount,
          type: type,
          category: category,
          date: date,
          provider: provider, // Passer le provider
        );
        break;
    }
  }

  /// Met à jour le solde d'un compte
  Future<void> updateAccountBalance(
    String userId,
    String accountId,
    AccountType accountType,
    double newBalance,
  ) async {
    switch (accountType) {
      case AccountType.bank:
        await _updateClassicAccountBalance(userId, accountId, newBalance);
        break;

      case AccountType.mobileMoney:
        await _updateMobileMoneyAccountBalance(userId, accountId, newBalance);
        break;
    }
  }

  // Méthodes privées pour les comptes classiques
  Future<List<TransactionModel>> _getClassicTransactions(String userId) async {
    final repository = ref.read(firebaseTransactionRepositoryProvider);
    return await repository.getAllTransactions(userId: userId);
  }

  Future<List<TransactionModel>> _getClassicAccountTransactions(
    String userId,
    String accountId,
  ) async {
    final transactions = await _getClassicTransactions(userId);
    return transactions.where((t) => t.accountId == accountId).toList();
  }

  Future<void> _createClassicTransaction({
    required String userId,
    required String accountId,
    required String title,
    required String description,
    required double amount,
    required TransactionType type,
    required String category,
    required DateTime date,
  }) async {
    // Utiliser le repository directement pour éviter la dépendance circulaire
    final repository = ref.read(firebaseTransactionRepositoryProvider);
    await repository.createTransaction(
      userId: userId,
      accountId: accountId,
      title: title,
      description: description,
      amount: amount,
      type: type,
      category: category,
      date: date,
    );
  }

  Future<void> _updateClassicAccountBalance(
    String userId,
    String accountId,
    double newBalance,
  ) async {
    final accountsAsync = ref.read(accountsProvider(userId));
    final accounts = accountsAsync.when(
      data: (data) => data,
      loading: () => <AccountModel>[],
      error: (error, stackTrace) => <AccountModel>[],
    );
    final account = accounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => throw Exception('Compte non trouvé'),
    );

    final updatedAccount = account.copyWith(currentBalance: newBalance);
    final notifier = ref.read(accountNotifierProvider.notifier);
    await notifier.updateAccount(updatedAccount);
  }

  // Méthodes privées pour les comptes Mobile Money
  Future<List<MobileMoneyTransaction>> _getMobileMoneyTransactions(
    String userId,
  ) async {
    try {
      final repository = ref.read(mobileMoneyTransactionRepositoryProvider);
      final transactions = await repository.getTransactions(userId: userId);
      AppLogger.info(
        '📱 Récupéré ${transactions.length} transactions Mobile Money pour $userId',
      );
      return transactions;
    } catch (e, st) {
      AppLogger.error('❌ Erreur récupération transactions Mobile Money', e, st);
      return [];
    }
  }

  Future<List<MobileMoneyTransaction>> _getMobileMoneyAccountTransactions(
    String userId,
    String accountId,
  ) async {
    final transactions = await _getMobileMoneyTransactions(userId);
    return transactions
        .where((t) => t.mobileMoneyAccountId == accountId)
        .toList();
  }

  Future<void> _createMobileMoneyTransaction({
    required String userId,
    required String accountId,
    required String title,
    required String description,
    required double amount,
    required TransactionType type,
    required String category,
    required DateTime date,
    MobileMoneyProvider? provider, // Ajout du provider optionnel
  }) async {
    // Récupérer le compte pour obtenir le provider
    final accountsAsync = ref.read(mobileMoneyAccountsProvider(userId));
    final accounts = accountsAsync.when(
      data: (data) => data,
      loading: () => <MobileMoneyAccount>[],
      error: (error, stackTrace) => <MobileMoneyAccount>[],
    );
    final account = accounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => throw Exception('Compte Mobile Money non trouvé'),
    );

    final transaction = MobileMoneyTransaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      mobileMoneyAccountId: accountId,
      provider: account.provider, // Utiliser le provider du compte
      externalId: DateTime.now().millisecondsSinceEpoch.toString(),
      type: _convertTransactionTypeToMobileMoney(type),
      status: MobileMoneyTransactionStatus.completed,
      amount: amount,
      currency: 'FCFA',
      description: description,
      transactionDate: date,
      imported: false,
      createdAt: DateTime.now(),
    );

    final repository = ref.read(mobileMoneyTransactionRepositoryProvider);
    await repository.createTransaction(transaction);

    // Mettre à jour le solde du compte
    final currentBalance = account.currentBalance;
    double newBalance;

    switch (type) {
      case TransactionType.income:
        newBalance = currentBalance + amount;
        break;
      case TransactionType.expense:
        newBalance = currentBalance - amount;
        break;
      case TransactionType.transfer:
        newBalance = currentBalance - amount;
        break;
    }

    await _updateMobileMoneyAccountBalance(userId, accountId, newBalance);
  }

  Future<void> _updateMobileMoneyAccountBalance(
    String userId,
    String accountId,
    double newBalance,
  ) async {
    final accountsAsync = ref.read(mobileMoneyAccountsProvider(userId));
    final accounts = accountsAsync.when(
      data: (data) => data,
      loading: () => <MobileMoneyAccount>[],
      error: (error, stackTrace) => <MobileMoneyAccount>[],
    );
    final account = accounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => throw Exception('Compte Mobile Money non trouvé'),
    );

    final updatedAccount = account.copyWith(currentBalance: newBalance);
    final repository = ref.read(mobileMoneyAccountRepositoryProvider);
    await repository.updateAccount(updatedAccount);
  }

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

  /// Calcule le solde total unifié (comptes bancaires + Mobile Money + Épargnes)
  Future<double> calculateTotalBalance(String userId) async {
    try {
      AppLogger.info('🔄 Calcul solde total unifié pour $userId...');

      // 1. Récupérer le solde des comptes bancaires
      final bankRepository = ref.read(firebaseTransactionRepositoryProvider);
      final bankBalance = await bankRepository.calculateBalance(userId: userId);
      AppLogger.info('💰 Solde bancaire: $bankBalance FCFA');

      // 2. Récupérer les soldes des comptes Mobile Money
      final mmRepository = ref.read(mobileMoneyAccountRepositoryProvider);
      final mmAccounts = await mmRepository.getAccounts(userId);

      double mmBalance = 0;
      for (var account in mmAccounts) {
        mmBalance += account.currentBalance;
        AppLogger.info(
          '💰 Compte MM: ${account.accountName} - Solde: ${account.currentBalance} FCFA',
        );
      }
      AppLogger.info('💰 Solde Mobile Money total: $mmBalance FCFA');

      // 3. Récupérer les montants des objectifs d'épargne
      final savingsRepository = ref.read(savingsGoalRepositoryProvider);
      final savingsGoals = await savingsRepository.getByUserId(userId);

      double totalSavings = 0;
      for (var goal in savingsGoals) {
        totalSavings += goal.currentAmount;
        AppLogger.info(
          '🏦 Épargne: ${goal.name} - Montant: ${goal.currentAmount} FCFA',
        );
      }
      AppLogger.info('🏦 Total épargnes: $totalSavings FCFA');

      // 4. Calculer le patrimoine total (tous les comptes + épargnes)
      final totalBalance = bankBalance + mmBalance + totalSavings;
      AppLogger.info(
        '🎯 Patrimoine total: $totalBalance FCFA (Banque: $bankBalance + MM: $mmBalance + Épargnes: $totalSavings)',
      );

      return totalBalance;
    } catch (e, st) {
      AppLogger.error('❌ Erreur calcul solde total unifié', e, st);
      return 0.0;
    }
  }

  /// Calcule le solde disponible (sans les épargnes bloquées)
  Future<double> calculateAvailableBalance(String userId) async {
    try {
      AppLogger.info('🔄 Calcul solde disponible pour $userId...');

      // Solde bancaire
      final bankRepository = ref.read(firebaseTransactionRepositoryProvider);
      final bankBalance = await bankRepository.calculateBalance(userId: userId);

      // Solde Mobile Money
      final mmRepository = ref.read(mobileMoneyAccountRepositoryProvider);
      final mmAccounts = await mmRepository.getAccounts(userId);
      double mmBalance = 0;
      for (var account in mmAccounts) {
        mmBalance += account.currentBalance;
      }

      // Solde disponible = Banque + MM (sans les épargnes)
      final availableBalance = bankBalance + mmBalance;
      AppLogger.info('💳 Solde disponible: $availableBalance FCFA');

      return availableBalance;
    } catch (e, st) {
      AppLogger.error('❌ Erreur calcul solde disponible', e, st);
      return 0.0;
    }
  }

  /// Vérifie si une transaction peut être effectuée sans causer de solde négatif
  Future<bool> validateBalanceForTransaction({
    required String userId,
    required String accountId,
    required AccountType accountType,
    required double amount,
    required TransactionType type,
  }) async {
    try {
      // Seules les dépenses et transferts peuvent causer un solde négatif
      if (type == TransactionType.income) {
        return true; // Revenus toujours valides
      }

      double currentBalance = 0;

      // Récupérer le solde actuel du compte
      switch (accountType) {
        case AccountType.bank:
          final accountsAsync = ref.read(accountsProvider(userId));
          final accounts = accountsAsync.when(
            data: (data) => data,
            loading: () => <AccountModel>[],
            error: (error, stackTrace) => <AccountModel>[],
          );
          final account = accounts.firstWhere(
            (a) => a.id == accountId,
            orElse: () => throw Exception('Compte bancaire non trouvé'),
          );
          currentBalance = account.currentBalance;
          break;

        case AccountType.mobileMoney:
          final accountsAsync = ref.read(mobileMoneyAccountsProvider(userId));
          final accounts = accountsAsync.when(
            data: (data) => data,
            loading: () => <MobileMoneyAccount>[],
            error: (error, stackTrace) => <MobileMoneyAccount>[],
          );
          final account = accounts.firstWhere(
            (a) => a.id == accountId,
            orElse: () => throw Exception('Compte Mobile Money non trouvé'),
          );
          currentBalance = account.currentBalance;
          break;
      }

      // Vérifier que le solde après transaction ne sera pas négatif
      final newBalance = currentBalance - amount;

      if (newBalance < 0) {
        AppLogger.warning(
          '⚠️ Validation échouée: Solde insuffisant. Actuel: $currentBalance, '
          'Requis: $amount, Restant: $newBalance',
        );
        return false;
      }

      AppLogger.info(
        '✅ Validation réussie: Solde actuel $currentBalance >= $amount',
      );
      return true;
    } catch (e, st) {
      AppLogger.error('❌ Erreur validation solde', e, st);
      return false;
    }
  }

  /// Stream unifié qui combine les transactions bancaires et Mobile Money
  Stream<List<UnifiedTransaction>> getUnifiedTransactionsStream(String userId) {
    AppLogger.info('🔄 Création stream unifié pour userId: $userId');
    final controller = StreamController<List<UnifiedTransaction>>.broadcast();

    final bankRepository = ref.read(firebaseTransactionRepositoryProvider);
    final mmRepository = ref.read(mobileMoneyTransactionRepositoryProvider);

    List<TransactionModel> latestBankTransactions = [];
    List<MobileMoneyTransaction> latestMMTransactions = [];

    void emitCombined() {
      final unifiedTransactions = <UnifiedTransaction>[];

      // Ajouter les transactions bancaires
      for (final transaction in latestBankTransactions) {
        unifiedTransactions.add(UnifiedTransaction.fromClassic(transaction));
      }

      // Ajouter les transactions Mobile Money
      for (final transaction in latestMMTransactions) {
        unifiedTransactions.add(
          UnifiedTransaction.fromMobileMoney(transaction),
        );
      }

      // Trier par date (plus récent en premier)
      unifiedTransactions.sort((a, b) => b.date.compareTo(a.date));

      AppLogger.info(
        '📊 Stream unifié: ${latestBankTransactions.length} bancaires + ${latestMMTransactions.length} MM = ${unifiedTransactions.length} total',
      );

      if (!controller.isClosed) {
        controller.add(unifiedTransactions);
      }
    }

    // Écouter les transactions bancaires
    final bankSubscription = bankRepository
        .watchTransactions(userId: userId)
        .listen(
          (transactions) {
            latestBankTransactions = transactions;
            emitCombined();
          },
          onError: (e, st) {
            AppLogger.error('❌ Erreur stream bancaire', e, st);
          },
        );

    // Écouter les transactions Mobile Money
    AppLogger.info('📱 Configuration listener Mobile Money pour $userId...');
    final mmSubscription = mmRepository
        .watchTransactions(userId: userId)
        .listen(
          (transactions) {
            AppLogger.info(
              '📱 Mobile Money stream reçu: ${transactions.length} transactions',
            );
            latestMMTransactions = transactions;
            emitCombined();
          },
          onError: (e, st) {
            AppLogger.error('❌ Erreur stream Mobile Money', e, st);
          },
        );

    // Gérer la fermeture du controller
    controller.onCancel = () async {
      await bankSubscription.cancel();
      await mmSubscription.cancel();
      await controller.close();
    };

    return controller.stream;
  }
}

/// Classe unifiée pour représenter une transaction de n'importe quel type de compte
class UnifiedTransaction {
  final String id;
  final String userId;
  final String accountId;
  final AccountType accountType;
  final String title;
  final double amount;
  final TransactionType type;
  final String? categoryId;
  final String? categoryName;
  final String? description;
  final DateTime date;
  final String? reference;
  final MobileMoneyProvider? mobileMoneyProvider;
  final String? mobileMoneyNumber;

  const UnifiedTransaction({
    required this.id,
    required this.userId,
    required this.accountId,
    required this.accountType,
    required this.title,
    required this.amount,
    required this.type,
    this.categoryId,
    this.categoryName,
    this.description,
    required this.date,
    this.reference,
    this.mobileMoneyProvider,
    this.mobileMoneyNumber,
  });

  /// Convertit une transaction bancaire classique en UnifiedTransaction
  factory UnifiedTransaction.fromClassic(TransactionModel transaction) {
    return UnifiedTransaction(
      id: transaction.id,
      userId: transaction.userId,
      accountId: transaction.accountId ?? '',
      accountType: AccountType.bank,
      title: transaction.title,
      amount: transaction.amount,
      type: transaction.type,
      categoryId: null,
      categoryName: transaction.category,
      description: transaction.description,
      date: transaction.date.toDate(),
      reference: null,
    );
  }

  /// Convertit une transaction Mobile Money en UnifiedTransaction
  factory UnifiedTransaction.fromMobileMoney(
    MobileMoneyTransaction transaction,
  ) {
    // Convertir MobileMoneyTransactionType en TransactionType
    final TransactionType transactionType = switch (transaction.type) {
      MobileMoneyTransactionType.deposit => TransactionType.income,
      MobileMoneyTransactionType.withdrawal => TransactionType.expense,
      MobileMoneyTransactionType.transfer => TransactionType.transfer,
      MobileMoneyTransactionType.payment => TransactionType.expense,
      MobileMoneyTransactionType.refund => TransactionType.income,
      MobileMoneyTransactionType.fee => TransactionType.expense,
    };

    // Utiliser la description comme catégorie pour les transactions Mobile Money
    // ou une catégorie par défaut basée sur le type
    String category = transaction.description;
    if (category.isEmpty || category == transaction.type.name) {
      category = switch (transaction.type) {
        MobileMoneyTransactionType.payment => 'Services',
        MobileMoneyTransactionType.deposit => 'Revenu',
        MobileMoneyTransactionType.withdrawal => 'Retrait',
        MobileMoneyTransactionType.transfer => 'Transfert',
        MobileMoneyTransactionType.refund => 'Remboursement',
        MobileMoneyTransactionType.fee => 'Frais',
      };
    }

    return UnifiedTransaction(
      id: transaction.id,
      userId: transaction.userId,
      accountId: transaction.mobileMoneyAccountId,
      accountType: AccountType.mobileMoney,
      title: transaction.description,
      amount: transaction.amount,
      type: transactionType,
      categoryId: null,
      categoryName: category,
      description: transaction.description,
      date: transaction.transactionDate,
      reference: transaction.externalId,
      mobileMoneyProvider: transaction.provider,
      mobileMoneyNumber: transaction.counterparty,
    );
  }

  /// Convertit UnifiedTransaction en TransactionModel (pour compatibilité)
  TransactionModel toClassicTransaction() {
    return TransactionModel(
      id: id,
      userId: userId,
      accountId: accountId,
      title: title,
      description: description ?? '',
      amount: amount,
      type: type,
      category: categoryName ?? 'Autre',
      source: null,
      date: Timestamp.fromDate(date),
      createdAt: Timestamp.fromDate(date),
    );
  }

  /// Convertit une liste de UnifiedTransaction en TransactionModel
  static List<TransactionModel> toClassicTransactions(
    List<UnifiedTransaction> unifiedTransactions,
  ) {
    return unifiedTransactions.map((ut) => ut.toClassicTransaction()).toList();
  }
}

/// Types de comptes unifiés
enum AccountType { bank, mobileMoney }

/// Provider pour les transactions unifiées
final unifiedTransactionsProvider =
    FutureProvider.family<List<UnifiedTransaction>, String>((
      ref,
      userId,
    ) async {
      final service = ref.read(unifiedTransactionServiceProvider);
      return service.getAllTransactions(userId);
    });

/// Provider pour le solde disponible (sans les épargnes bloquées)
final availableBalanceProvider = FutureProvider.family<double, String>((
  ref,
  userId,
) async {
  final service = ref.read(unifiedTransactionServiceProvider);
  return await service.calculateAvailableBalance(userId);
});
