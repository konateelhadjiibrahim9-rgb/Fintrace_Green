const fs = require('fs');
const path = require('path');

const rules = fs.readFileSync(
  path.resolve(__dirname, '../../../firestore.rules'),
  'utf8',
);

function blockFor(collection) {
  const match = rules.match(
    new RegExp(`match /${collection}/\\{[^}]+\\} \\{([\\s\\S]*?)\\n    \\}`, 'm'),
  );
  return match?.[1] || '';
}

describe('Firestore payment schema protection', () => {
  test('retires the legacy paymentTransactions collection', () => {
    expect(blockFor('paymentTransactions')).toContain(
      'allow read, write: if false;',
    );
  });

  test('keeps the canonical payment ledger backend-write-only', () => {
    const block = blockFor('payment_transactions');
    expect(block).toMatch(
      /allow read: if (signedIn\(\) && )?request\.auth\.uid == resource\.data\.userId;/,
    );
    expect(block).toContain('allow create, update, delete: if false;');
  });

  test('keeps subscriptions backend-write-only for clients', () => {
    const block = blockFor('subscriptions');
    expect(block).toContain('allow create, update: if false;');
    expect(block).toContain('allow delete: if false;');
  });
});
