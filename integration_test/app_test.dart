import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fin_trace/core/config/firebase_environment.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/budget_model.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/repositories/account_repository.dart';
import 'package:fin_trace/data/repositories/firebase_budget_repository.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_account_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_transaction_repository.dart';
import 'package:fin_trace/data/services/firebase_service.dart';
import 'package:fin_trace/data/services/database_reset_service.dart';
import 'package:fin_trace/data/services/sync_service.dart';
import 'package:fin_trace/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('parcours FinTrace complet sur Firebase Emulator Suite', (
    tester,
  ) async {
    // This check happens before app.main() and therefore before any write.
    FirebaseEnvironment.assertIsolatedIntegrationTest();
    await app.main();
    await tester.pump(const Duration(seconds: 1));
    FirebaseEnvironment.verifyInitializedTarget();

    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;
    final firebaseService = FirebaseService();
    final accountRepository = AccountRepository(firestore: firestore);
    final mobileMoneyAccountRepository = MobileMoneyAccountRepository();
    final transactionRepository = FirebaseTransactionRepository();
    final mobileMoneyTransactionRepository = MobileMoneyTransactionRepository();
    final budgetRepository = FirebaseBudgetRepository();
    final syncService = SyncService();
    final resetService = DatabaseResetService(firestore: firestore);

    final suffix = DateTime.now().microsecondsSinceEpoch;
    final email = 'integration-$suffix@fintrace-emulator.test';
    const password = 'FintraceTest123!';
    User? user;
    String? accountId;
    String? incomeId;
    String? expenseId;
    String? offlineId;
    String? budgetId;

    try {
      // Auth and user profile are created only in the local emulator.
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final authenticatedUser = credential.user;
      if (authenticatedUser == null) {
        throw StateError('L’émulateur Auth n’a pas retourné d’utilisateur.');
      }
      user = authenticatedUser;
      final userId = authenticatedUser.uid;
      await firebaseService.createUser(
        uid: userId,
        email: email,
        fullName: 'FinTrace Emulator Test',
      );

      // A Mobile Money account with a zero opening balance must not create
      // an automatic financial transaction.
      final createdMobileMoneyAccountId = 'mobile-money-$suffix';
      final account = AccountModel(
        id: createdMobileMoneyAccountId,
        userId: userId,
        name: 'Mobile Money Emulator',
        type: 'MOBILE_MONEY',
        initialBalance: 0,
        currentBalance: 0,
        currency: 'XOF',
        provider: 'wave',
        phoneNumber: '+2250700000000',
        isDefault: true,
        color: '#1F77F2',
        icon: '📱',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await accountRepository.createAccount(account);

      final openingTransactions = await firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions')
          .where('userId', isEqualTo: userId)
          .where('mobileMoneyAccountId', isEqualTo: createdMobileMoneyAccountId)
          .get();
      expect(openingTransactions.docs, isEmpty);

      // Mobile Money transactions use their dedicated DTO/repository and must
      // never resolve the Mobile Money account in users/{uid}/accounts.
      final mobileMoneyDeposit = MobileMoneyTransaction(
        id: 'mobile-deposit-$suffix',
        userId: userId,
        mobileMoneyAccountId: createdMobileMoneyAccountId,
        provider: MobileMoneyProvider.wave,
        externalId: 'mobile-deposit-external-$suffix',
        type: MobileMoneyTransactionType.deposit,
        status: MobileMoneyTransactionStatus.completed,
        amount: 1700000,
        currency: 'XOF',
        description: 'Dépôt Mobile Money de test',
        transactionDate: DateTime.now(),
        createdAt: DateTime.now(),
      );
      final createdMobileMoneyTransaction = await mobileMoneyTransactionRepository
          .createTransaction(mobileMoneyDeposit);
      final replayedMobileMoneyTransaction =
          await mobileMoneyTransactionRepository.createTransaction(
            mobileMoneyDeposit,
          );
      expect(replayedMobileMoneyTransaction.id, createdMobileMoneyTransaction.id);
      expect(
        (await mobileMoneyAccountRepository.getAccount(
          userId,
          createdMobileMoneyAccountId,
        ))?.currentBalance,
        1700000,
      );

      final mobileMoneyPayment = mobileMoneyDeposit.copyWith(
        id: 'mobile-payment-$suffix',
        externalId: 'mobile-payment-external-$suffix',
        type: MobileMoneyTransactionType.payment,
        amount: 250000,
        description: 'Paiement Mobile Money de test',
      );
      await mobileMoneyTransactionRepository.createTransaction(
        mobileMoneyPayment,
      );
      expect(
        (await mobileMoneyAccountRepository.getAccount(
          userId,
          createdMobileMoneyAccountId,
        ))?.currentBalance,
        1450000,
      );

      // The generic TransactionModel/repository contract is the bank DTO.
      // Keep a distinct bank account for income/expense/offline scenarios;
      // a Mobile Money id must never be resolved in users/{uid}/accounts.
      final createdAccountId = 'bank-$suffix';
      accountId = createdAccountId;
      await accountRepository.createAccount(
        AccountModel(
          id: createdAccountId,
          userId: userId,
          name: 'Bank Emulator',
          type: 'BANK',
          initialBalance: 0,
          currentBalance: 0,
          currency: 'XOF',
          isDefault: true,
          color: '#1F77F2',
          icon: '🏦',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      final income = await transactionRepository.createTransaction(
        userId: userId,
        accountId: createdAccountId,
        title: 'Revenu de test',
        description: 'Registre canonique Emulator Suite',
        amount: 1700000,
        type: TransactionType.income,
        category: 'Revenu',
        source: 'integration-test',
        date: DateTime.now(),
      );
      incomeId = income.id;

      // Replaying the same transaction ID must be a no-op for the ledger and
      // the materialized account balance.
      final replayedIncome = await transactionRepository
          .createOfflineTransaction(transaction: income);
      expect(replayedIncome.id, income.id);
      expect(
        (await accountRepository.getAccountById(
          userId,
          createdAccountId,
        ))?.currentBalance,
        1700000,
      );

      // The same idempotency key must reject only a genuinely changed
      // payload. Temporal values are canonicalized by the backend, while
      // amount, account and millisecond-level date changes remain conflicts.
      for (final changedIncome in <TransactionModel>[
        income.copyWith(amount: income.amount + 1),
        income.copyWith(accountId: 'different-account-$suffix'),
        income.copyWith(
          date: Timestamp.fromDate(
            income.date.toDate().add(const Duration(milliseconds: 1)),
          ),
        ),
      ]) {
        await expectLater(
          transactionRepository.createOfflineTransaction(
            transaction: changedIncome,
          ),
          throwsA(isA<StateError>()),
        );
      }
      expect(
        (await accountRepository.getAccountById(
          userId,
          createdAccountId,
        ))?.currentBalance,
        1700000,
      );

      // A client cannot turn the create-only marker into an update bypass.
      await expectLater(
        firestore.collection('transactions').doc(income.id).set({
          '_fintraceCreateAttempt': true,
        }, SetOptions(merge: true)),
        throwsA(isA<FirebaseException>()),
      );

      // A normal edit removes the internal marker and remains authorized.
      await transactionRepository.updateTransaction(
        userId: userId,
        transactionId: income.id,
        accountId: createdAccountId,
        title: 'Revenu de test modifié',
        description: income.description,
        amount: income.amount,
        type: income.type,
        category: income.category,
        source: income.source,
        date: income.date.toDate(),
      );

      final afterIncome = await accountRepository.getAccountById(
        userId,
        createdAccountId,
      );
      expect(afterIncome?.currentBalance, 1700000);

      final expense = await transactionRepository.createTransaction(
        userId: userId,
        accountId: createdAccountId,
        title: 'Dépense de test',
        description: 'Vérification du débit atomique',
        amount: 250000,
        type: TransactionType.expense,
        category: 'Alimentation',
        source: 'integration-test',
        date: DateTime.now(),
      );
      expenseId = expense.id;

      final afterExpense = await accountRepository.getAccountById(
        userId,
        createdAccountId,
      );
      expect(afterExpense?.currentBalance, 1450000);
      expect(
        await transactionRepository.calculateBalance(userId: userId),
        1450000,
      );

      final createdBudgetId = 'budget-$suffix';
      budgetId = createdBudgetId;
      await budgetRepository.createBudget(
        BudgetModel(
          id: createdBudgetId,
          userId: userId,
          category: 'Alimentation',
          limitAmount: 500000,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      final budgets = await budgetRepository.getBudgetsByUserId(userId);
      expect(budgets.map((budget) => budget.id), contains(createdBudgetId));

      // Exercise the offline queue and stable-ID replay. Replaying the same
      // item must not create a second ledger entry or debit the account twice.
      await syncService.clearSyncQueue();
      final createdOfflineId = 'offline-$suffix';
      offlineId = createdOfflineId;
      final offlineTransaction = TransactionModel(
        id: createdOfflineId,
        userId: userId,
        accountId: accountId,
        title: 'Transaction hors ligne',
        description: 'Synchronisation isolée',
        amount: 5000,
        type: TransactionType.expense,
        category: 'Autre',
        source: 'offline',
        date: Timestamp.now(),
        createdAt: Timestamp.now(),
      );
      await syncService.addToSyncQueue(offlineTransaction);
      expect(syncService.getPendingCount(), 1);
      final concurrentRetries = await Future.wait([
        transactionRepository.createOfflineTransaction(
          transaction: offlineTransaction,
        ),
        transactionRepository.createOfflineTransaction(
          transaction: offlineTransaction,
        ),
      ]);
      expect(
        concurrentRetries.map((transaction) => transaction.id),
        everyElement(createdOfflineId),
      );
      await transactionRepository.createOfflineTransaction(
        transaction: offlineTransaction,
      );
      final offlineLedger = await firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .where('id', isEqualTo: createdOfflineId)
          .get();
      expect(offlineLedger.docs, hasLength(1));
      expect(syncService.getPendingCount(), 1);
      await syncService.markAsSynced('transaction_$createdOfflineId');
      expect(syncService.getPendingCount(), 0);

      final afterSync = await accountRepository.getAccountById(
        userId,
        createdAccountId,
      );
      expect(afterSync?.currentBalance, 1445000);

      // A transaction ID owned by another user must not be replayable. The
      // second user has an account so the repository reaches the protected
      // ledger write, while the failed transaction must leave that account at
      // its original balance.
      User? otherUser;
      String? otherAccountId;
      try {
        final otherEmail = 'integration-other-$suffix@fintrace-emulator.test';
        final otherCredential = await auth.createUserWithEmailAndPassword(
          email: otherEmail,
          password: password,
        );
        otherUser = otherCredential.user;
        if (otherUser == null) {
          throw StateError('Le second utilisateur de test est introuvable.');
        }
        final otherUserId = otherUser.uid;
        await firebaseService.createUser(
          uid: otherUserId,
          email: otherEmail,
          fullName: 'FinTrace Other Emulator Test',
        );
        otherAccountId = 'other-account-$suffix';
        await accountRepository.createAccount(
          AccountModel(
            id: otherAccountId,
            userId: otherUserId,
            name: 'Other Emulator Account',
            type: 'BANK',
            initialBalance: 0,
            currentBalance: 0,
            currency: 'XOF',
            isDefault: true,
            color: '#1F77F2',
            icon: '🏦',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );

        final crossUserReplay = offlineTransaction.copyWith(
          userId: otherUserId,
          accountId: otherAccountId,
          // A credit reaches the protected transaction write without
          // requiring an opening balance on the foreign account.
          type: TransactionType.income,
        );
        await expectLater(
          transactionRepository.createOfflineTransaction(
            transaction: crossUserReplay,
          ),
          throwsA(isA<StateError>()),
        );
        expect(
          (await accountRepository.getAccountById(
            otherUserId,
            otherAccountId,
          ))?.currentBalance,
          0,
        );
      } finally {
        if (otherUser != null) {
          final otherUserId = otherUser.uid;
          if (otherAccountId != null) {
            final otherTransactions = await transactionRepository
                .getAllTransactions(userId: otherUserId);
            for (final otherTransaction in otherTransactions) {
              await transactionRepository.deleteTransaction(
                userId: otherUserId,
                transactionId: otherTransaction.id,
              );
            }
            await accountRepository.deleteAccount(otherUserId, otherAccountId);
          }
          await resetService.resetUserDatabase(otherUserId);
          await otherUser.delete();
          await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        }
      }
    } finally {
      // Cleanup is best-effort; emulators:exec also discards the emulator
      // process and its in-memory data after this test completes.
      await syncService.clearSyncQueue();
      if (user != null) {
        final userId = user.uid;
        await resetService.resetUserDatabase(userId);
        await user.delete();
      }
    }
  });
}
