import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fin_trace/core/config/firebase_environment.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/data/models/savings_goal_model.dart';
import 'package:fin_trace/data/repositories/account_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_account_repository.dart';
import 'package:fin_trace/data/repositories/mobile_money_transaction_repository.dart';
import 'package:fin_trace/data/repositories/savings_goal_repository.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';
import 'package:fin_trace/data/services/firebase_service.dart';
import 'package:fin_trace/data/services/database_reset_service.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('épargne Option A reste une affectation atomique', (
    tester,
  ) async {
    FirebaseEnvironment.assertIsolatedIntegrationTest();
    await app.main();
    await tester.pump(const Duration(seconds: 1));
    FirebaseEnvironment.verifyInitializedTarget();

    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;
    final firebaseService = FirebaseService();
    final accountRepository = AccountRepository(firestore: firestore);
    final mobileMoneyAccountRepository = MobileMoneyAccountRepository();
    final mobileMoneyTransactionRepository = MobileMoneyTransactionRepository();
    final savingsRepository = SavingsGoalRepository(firestore: firestore);
    final transactionRepository = FirebaseTransactionRepository();
    final resetService = DatabaseResetService(firestore: firestore);
    final container = ProviderContainer();

    final suffix = DateTime.now().microsecondsSinceEpoch;
    const password = 'FintraceTest123!';
    final email = 'savings-$suffix@fintrace-emulator.test';
    User? user;
    String? accountAId;
    String? accountBId;
    String? mobileMoneyId;
    String? mobileMoneyBId;
    String? goalAId;
    String? goalBId;
    String? goalInsufficientId;
    String? goalMobileMoneyId;
    String? goalMobileMoneyBId;
    User? otherUser;
    String? otherEmail;
    var mobileMoneyContributionDeleted = false;

    SavingsGoalModel goal({
      required String id,
      required String userId,
      required String sourceAccountId,
    }) {
      final now = DateTime.now();
      return SavingsGoalModel(
        id: id,
        userId: userId,
        name: id,
        description: 'Option A integration test',
        targetAmount: 500000,
        currentAmount: 0,
        deadline: now.add(const Duration(days: 30)),
        icon: '🎯',
        color: '#1F77F2',
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
        sourceAccountIds: [sourceAccountId],
      );
    }

    Future<double> total(String userId) async {
      container.invalidate(unifiedTotalBalanceProvider(userId));
      return container.read(unifiedTotalBalanceProvider(userId).future);
    }

    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      user = credential.user;
      if (user == null) throw StateError('Utilisateur de test introuvable');
      final userId = user.uid;
      await firebaseService.createUser(
        uid: userId,
        email: email,
        fullName: 'Savings Option A Test',
      );

      accountAId = 'savings-account-a-$suffix';
      await accountRepository.createAccount(
        AccountModel(
          id: accountAId,
          userId: userId,
          name: 'Compte A',
          type: 'CHECKING',
          initialBalance: 100000,
          currentBalance: 100000,
          currency: 'XOF',
          isDefault: true,
          color: '#1F77F2',
          icon: '🏦',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      goalAId = 'savings-goal-a-$suffix';
      await savingsRepository.create(
        goal(id: goalAId, userId: userId, sourceAccountId: accountAId),
      );

      // 100,000 from a 100,000 account leaves the account at zero. The goal
      // records the allocation, but it does not increase total wealth.
      await savingsRepository.contribute(
        userId: userId,
        goalId: goalAId,
        sourceAccountId: accountAId,
        sourceType: SavingsGoalSourceAccountType.bank,
        amount: 100000,
        contributionId: 'contribution-a-$suffix',
      );
      expect(
        (await accountRepository.getAccountById(
          userId,
          accountAId,
        ))!.currentBalance,
        0,
      );
      expect(
        (await savingsRepository.getByUserId(userId)).single.currentAmount,
        100000,
      );
      expect(await total(userId), 0);

      // 30,000 from another 100,000 account leaves exactly 70,000 in the
      // account and exactly 30,000 in the goal.
      accountBId = 'savings-account-b-$suffix';
      await accountRepository.createAccount(
        AccountModel(
          id: accountBId,
          userId: userId,
          name: 'Compte B',
          type: 'CHECKING',
          initialBalance: 100000,
          currentBalance: 100000,
          currency: 'XOF',
          isDefault: false,
          color: '#1F77F2',
          icon: '🏦',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      goalBId = 'savings-goal-b-$suffix';
      await savingsRepository.create(
        goal(id: goalBId, userId: userId, sourceAccountId: accountBId),
      );
      final contributionB = 'contribution-b-$suffix';
      await savingsRepository.contribute(
        userId: userId,
        goalId: goalBId,
        sourceAccountId: accountBId,
        sourceType: SavingsGoalSourceAccountType.bank,
        amount: 30000,
        contributionId: contributionB,
      );
      await savingsRepository.contribute(
        userId: userId,
        goalId: goalBId,
        sourceAccountId: accountBId,
        sourceType: SavingsGoalSourceAccountType.bank,
        amount: 30000,
        contributionId: contributionB,
      );
      expect(
        (await accountRepository.getAccountById(
          userId,
          accountBId,
        ))!.currentBalance,
        70000,
      );
      expect(
        (await savingsRepository.getByUserId(
          userId,
        )).firstWhere((g) => g.id == goalBId).currentAmount,
        30000,
      );
      expect(await total(userId), 70000);
      final contributionTransactions = await transactionRepository
          .getAllTransactions(userId: userId);
      expect(
        contributionTransactions.where((t) => t.id == 'savings_$contributionB'),
        hasLength(1),
      );

      // An insufficient contribution must not alter either side of the
      // transaction or create a ledger entry.
      goalInsufficientId = 'savings-goal-insufficient-$suffix';
      await savingsRepository.create(
        goal(
          id: goalInsufficientId,
          userId: userId,
          sourceAccountId: accountBId,
        ),
      );
      await expectLater(
        savingsRepository.contribute(
          userId: userId,
          goalId: goalInsufficientId,
          sourceAccountId: accountBId,
          sourceType: SavingsGoalSourceAccountType.bank,
          amount: 70001,
          contributionId: 'contribution-insufficient-$suffix',
        ),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'HTTP status code',
            400,
          ),
        ),
      );
      expect(
        (await accountRepository.getAccountById(
          userId,
          accountBId,
        ))!.currentBalance,
        70000,
      );
      expect(
        (await savingsRepository.getByUserId(
          userId,
        )).firstWhere((g) => g.id == goalInsufficientId).currentAmount,
        0,
      );
      final afterRejected = await transactionRepository.getAllTransactions(
        userId: userId,
      );
      expect(
        afterRejected.where(
          (t) => t.id == 'savings_contribution-insufficient-$suffix',
        ),
        isEmpty,
      );

      // Editing and deleting the contribution reverses/reapplies only the
      // delta and never changes total wealth.
      await savingsRepository.updateContribution(
        userId: userId,
        contributionId: contributionB,
        sourceType: SavingsGoalSourceAccountType.bank,
        newAmount: 20000,
      );
      expect(
        (await accountRepository.getAccountById(
          userId,
          accountBId,
        ))!.currentBalance,
        80000,
      );
      expect(
        (await savingsRepository.getByUserId(
          userId,
        )).firstWhere((g) => g.id == goalBId).currentAmount,
        20000,
      );
      await savingsRepository.deleteContribution(
        userId: userId,
        contributionId: contributionB,
        sourceType: SavingsGoalSourceAccountType.bank,
      );
      expect(
        (await accountRepository.getAccountById(
          userId,
          accountBId,
        ))!.currentBalance,
        100000,
      );
      expect(
        (await savingsRepository.getByUserId(
          userId,
        )).firstWhere((g) => g.id == goalBId).currentAmount,
        0,
      );
      expect(await total(userId), 100000);

      // Mobile Money is also a source account, and its contribution is
      // atomic with its own canonical Mobile Money ledger.
      final requestedMobileMoneyId = 'savings-mm-$suffix';
      final mobileMoneyAccount = await mobileMoneyAccountRepository
          .createAccount(
            MobileMoneyAccount(
              id: requestedMobileMoneyId,
              userId: userId,
              provider: MobileMoneyProvider.orangeMoney,
              phoneNumber: '+2250700000000',
              accountName: 'MM Test',
              currentBalance: 50000,
              currency: 'XOF',
              isDefault: false,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );
      mobileMoneyId = mobileMoneyAccount.id;
      final secondMobileMoneyAccount = await mobileMoneyAccountRepository
          .createAccount(
            MobileMoneyAccount(
              id: 'savings-mm-b-$suffix',
              userId: userId,
              provider: MobileMoneyProvider.moovMoney,
              phoneNumber: '+2250700000001',
              accountName: 'MM Test B',
              currentBalance: 30000,
              currency: 'XOF',
              isDefault: false,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );
      mobileMoneyBId = secondMobileMoneyAccount.id;
      goalMobileMoneyId = 'savings-goal-mm-$suffix';
      await savingsRepository.create(
        goal(
          id: goalMobileMoneyId,
          userId: userId,
          sourceAccountId: mobileMoneyId,
        ),
      );
      goalMobileMoneyBId = 'savings-goal-mm-b-$suffix';
      await savingsRepository.create(
        goal(
          id: goalMobileMoneyBId,
          userId: userId,
          sourceAccountId: mobileMoneyBId,
        ),
      );
      expect(
        await mobileMoneyTransactionRepository.getTransactions(userId: userId),
        isEmpty,
      );
      await savingsRepository.contribute(
        userId: userId,
        goalId: goalMobileMoneyId,
        sourceAccountId: mobileMoneyId,
        sourceType: SavingsGoalSourceAccountType.mobileMoney,
        amount: 10000,
        contributionId: 'contribution-mm-$suffix',
      );
      expect(
        (await mobileMoneyAccountRepository.getAccount(
          userId,
          mobileMoneyId,
        ))!.currentBalance,
        40000,
      );
      expect(await total(userId), 170000);
      expect(
        await mobileMoneyTransactionRepository.getTransaction(
          userId,
          'savings_contribution-mm-$suffix',
        ),
        isNotNull,
      );
      await savingsRepository.updateContribution(
        userId: userId,
        contributionId: 'contribution-mm-$suffix',
        sourceType: SavingsGoalSourceAccountType.mobileMoney,
        newAmount: 5000,
      );
      expect(
        (await mobileMoneyAccountRepository.getAccount(
          userId,
          mobileMoneyId,
        ))!.currentBalance,
        45000,
      );
      expect(
        (await savingsRepository.getByUserId(
          userId,
        )).firstWhere((g) => g.id == goalMobileMoneyId).currentAmount,
        5000,
      );
      expect(await total(userId), 175000);
      await savingsRepository.deleteContribution(
        userId: userId,
        contributionId: 'contribution-mm-$suffix',
        sourceType: SavingsGoalSourceAccountType.mobileMoney,
      );
      mobileMoneyContributionDeleted = true;
      expect(
        (await mobileMoneyAccountRepository.getAccount(
          userId,
          mobileMoneyId,
        ))!.currentBalance,
        50000,
      );
      expect(
        (await savingsRepository.getByUserId(
          userId,
        )).firstWhere((g) => g.id == goalMobileMoneyId).currentAmount,
        0,
      );
      expect(await total(userId), 180000);
      expect(
        await mobileMoneyTransactionRepository.getTransaction(
          userId,
          'savings_contribution-mm-$suffix',
        ),
        isNull,
      );

      // A second authenticated user cannot contribute to the first user's
      // goal or account through the repository path.
      otherEmail = 'savings-other-$suffix@fintrace-emulator.test';
      final otherCredential = await auth.createUserWithEmailAndPassword(
        email: otherEmail,
        password: password,
      );
      otherUser = otherCredential.user;
      if (otherUser == null) throw StateError('Second test user introuvable');
      await firebaseService.createUser(
        uid: otherUser.uid,
        email: otherUser.email ?? otherEmail,
        fullName: 'Other Savings Test',
      );
      await expectLater(
        savingsRepository.contribute(
          userId: userId,
          goalId: goalAId,
          sourceAccountId: accountAId,
          sourceType: SavingsGoalSourceAccountType.bank,
          amount: 1,
          contributionId: 'cross-user-$suffix',
        ),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'HTTP status code',
            404,
          ),
        ),
      );
    } finally {
      container.dispose();
      if (user != null) {
        final userId = user.uid;
        await auth.signInWithEmailAndPassword(email: email, password: password);
        for (final goalId in [goalAId, goalInsufficientId, goalMobileMoneyId]) {
          if (goalId != null) {
            // Contributions are removed below before deleting their goals.
          }
        }
        try {
          await savingsRepository.deleteContribution(
            userId: userId,
            contributionId: 'contribution-a-$suffix',
            sourceType: SavingsGoalSourceAccountType.bank,
          );
        } catch (_) {}
        if (!mobileMoneyContributionDeleted) {
          try {
            await savingsRepository.deleteContribution(
              userId: userId,
              contributionId: 'contribution-mm-$suffix',
              sourceType: SavingsGoalSourceAccountType.mobileMoney,
            );
          } catch (_) {}
        }
        await resetService.resetUserDatabase(userId);
        await user.delete();
      }
      if (otherUser != null && otherEmail != null) {
        await auth.signInWithEmailAndPassword(
          email: otherEmail,
          password: password,
        );
        await resetService.resetUserDatabase(otherUser.uid);
        await auth.currentUser?.delete();
      }
    }
  });
}
