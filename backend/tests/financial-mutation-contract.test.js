const fs = require('node:fs');
const path = require('node:path');

const projectRoot = path.resolve(__dirname, '..', '..');

function readProjectFile(relativePath) {
  return fs.readFileSync(path.join(projectRoot, relativePath), 'utf8');
}

describe('financial mutation routing contract', () => {
  test('account, Mobile Money and savings repositories use backend mutations only', () => {
    const files = [
      'lib/data/repositories/account_repository.dart',
      'lib/data/repositories/mobile_money_account_repository.dart',
      'lib/data/repositories/savings_goal_repository.dart',
    ];

    for (const file of files) {
      const source = readProjectFile(file);
      expect(source).not.toMatch(/_firestore[\s\S]{0,120}\.(set|update|delete|runTransaction)\s*\(/);
      expect(source).not.toMatch(/_firebaseService\.firestore[\s\S]{0,120}\.(set|update|delete|runTransaction)\s*\(/);
    }

    const accounts = readProjectFile('lib/data/repositories/account_repository.dart');
    const mobileMoney = readProjectFile('lib/data/repositories/mobile_money_account_repository.dart');
    const savings = readProjectFile('lib/data/repositories/savings_goal_repository.dart');
    expect(accounts).toContain("'/accounts/me'");
    expect(accounts).toContain("'provider': account.provider");
    expect(accounts).toContain("'phoneNumber': account.phoneNumber");
    expect(accounts).toContain("'bankName': account.bankName");
    expect(mobileMoney).toContain("'/accounts/me'");
    expect(savings).toContain("'/savings-goals/");
    expect(savings).not.toContain('contributionId: _contributionMetadata');
  });

  test('legacy transaction writer is retired and public mutations use the API', () => {
    const source = readProjectFile('lib/data/repositories/firebase_transaction_repository.dart');
    expect(source).not.toContain('_writeNewTransaction');
    expect(source).not.toMatch(/runTransaction\(|firestoreTransaction\.(set|update|delete)/);
    expect(source).toContain("'/transactions'");
  });

  test('payment method mutations use the authenticated backend only', () => {
    const repository = readProjectFile('lib/data/repositories/payment_method_repository.dart');
    const service = readProjectFile('lib/data/services/payment_service.dart');
    const routes = readProjectFile('backend/src/routes/payments.routes.js');
    expect(repository).toContain("'/payments/methods/user'");
    expect(repository).not.toMatch(/_paymentMethodsCollection[\s\S]{0,180}\.(add|set|update|delete)\s*\(/);
    expect(service).not.toMatch(/_paymentMethodsCollection[\s\S]{0,180}\.(add|set|update|delete)\s*\(/);
    expect(routes).toContain("router.post('/methods/user'");
    expect(routes).toContain("router.post('/methods/user/:methodId/default'");
  });

  test('recurring schedules use one owner-scoped path and execute through transactions API', () => {
    const repository = readProjectFile('lib/data/repositories/recurring_transaction_repository.dart');
    const executor = readProjectFile('lib/data/services/recurring_transaction_execution_service.dart');
    expect(repository).toContain("collection('recurring_transactions')");
    expect(repository).not.toContain("collection('recurringTransactions')");
    expect(executor).toContain('getActiveByUserId(');
    expect(executor).toContain('markExecuted(');
    expect(executor).toContain('createTransaction(');
    expect(executor).not.toContain("collection('transactions').doc");
  });

  test('account migration and demo utilities route mutations through the backend', () => {
    const migration = readProjectFile('lib/data/services/transaction_account_migration_service.dart');
    const demo = readProjectFile('lib/data/services/demo_seeder_service.dart');
    expect(migration).toContain("'/transactions/migrate-account-id'");
    expect(migration).not.toMatch(/\.batch\(\)|\.set\(|\.update\(|\.delete\(/);
    expect(demo).toContain('createTransaction(');
    expect(demo).toContain('deleteTransaction(');
    expect(demo).not.toContain('batch.commit()');

    const setup = readProjectFile('lib/scripts/setup_test_accounts.dart');
    expect(setup).toContain('createTransaction(');
    expect(setup).not.toMatch(/collection\(['"]transactions['"]\)[\s\S]{0,240}\.(add|set|update|delete)\s*\(/);

    const appTest = readProjectFile('integration_test/app_test.dart');
    const savingsTest = readProjectFile('integration_test/savings_goal_option_a_test.dart');
    expect(appTest).not.toMatch(/collection\(['"]users['"]\)[\s\S]{0,160}\.delete\s*\(/);
    expect(savingsTest).not.toMatch(/collection\(['"]savings_goals['"]\)[\s\S]{0,160}\.delete\s*\(/);
    expect(appTest).toContain('DatabaseResetService');
    expect(savingsTest).toContain('DatabaseResetService');
  });

  test('backend contracts expose authenticated atomic mutation endpoints', () => {
    const accountsRoutes = readProjectFile('backend/src/routes/accounts.routes.js');
    const transactionsRoutes = readProjectFile('backend/src/routes/transactions.routes.js');
    const savingsRoutes = readProjectFile('backend/src/routes/savings-goals.routes.js');
    const paymentRoutes = readProjectFile('backend/src/routes/payments.routes.js');
    expect(accountsRoutes).toContain("router.post('/me'");
    expect(accountsRoutes).toContain("router.post('/me/reset'");
    expect(transactionsRoutes).toContain("router.post('/migrate-account-id'");
    expect(savingsRoutes).toContain("router.post('/:goalId/contributions'");
    expect(paymentRoutes).toContain("router.post('/methods/user'");
  });

  test('the self-service financial reset remains scoped to its owner document', () => {
    const accountService = readProjectFile('backend/src/services/account.service.js');
    const resetMethod = accountService.slice(accountService.indexOf('async resetUserFinancialData'));
    expect(resetMethod).toContain("userRef.collection('mobileMoneyTransactions')");
    expect(resetMethod).toContain("userRef.collection('savings_goals')");
    expect(resetMethod).toContain("userRef.collection('budgets')");
    expect(resetMethod).not.toContain("db.collection('mobileMoneyTransactions')");
    expect(resetMethod).not.toContain("db.collection('savings_goals')");
    expect(resetMethod).not.toContain("db.collection('budgets')");
  });
});
