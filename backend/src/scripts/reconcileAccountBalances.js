const { getDb } = require('../config/firebase');

const applyChanges = process.argv.includes('--apply');

function transactionDelta(transaction, accountId) {
  const amount = Number(transaction.amount) || 0;
  if (transaction.category === 'Solde initial' || transaction.source === 'Initialisation') {
    return 0;
  }
  if (transaction.type === 'income' && transaction.accountId === accountId) return amount;
  if (transaction.type === 'expense' && transaction.accountId === accountId) return -amount;
  if (transaction.type === 'transfer') {
    if (transaction.accountId === accountId) return -amount;
    if (transaction.toAccountId === accountId) return amount;
  }
  return 0;
}

async function reconcile() {
  const db = getDb();
  const users = await db.collection('users').get();
  let changed = 0;

  for (const user of users.docs) {
    const [accounts, transactions] = await Promise.all([
      user.ref.collection('accounts').get(),
      db.collection('transactions').where('userId', '==', user.id).get(),
    ]);
    const batch = db.batch();

    for (const account of accounts.docs) {
      const data = account.data();
      const openingBalance = Number(data.initialBalance) || 0;
      const calculatedBalance = transactions.docs.reduce(
        (balance, transaction) => balance + transactionDelta(transaction.data(), account.id),
        openingBalance,
      );
      const currentBalance = Number(data.currentBalance) || 0;
      if (currentBalance === calculatedBalance) continue;

      changed += 1;
      console.log(`${applyChanges ? 'UPDATE' : 'DRY RUN'} ${user.id}/${account.id}: ${currentBalance} -> ${calculatedBalance}`);
      if (applyChanges) {
        batch.update(account.ref, {
          currentBalance: calculatedBalance,
          updatedAt: new Date(),
          balanceSchemaVersion: 1,
        });
      }
    }
    if (applyChanges) await batch.commit();
  }

  console.log(`${applyChanges ? 'Réconciliation appliquée' : 'Simulation terminée'}: ${changed} compte(s) concerné(s).`);
}

reconcile().catch((error) => {
  console.error('Réconciliation des soldes échouée:', error);
  process.exitCode = 1;
});
