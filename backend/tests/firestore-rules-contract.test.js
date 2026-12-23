const fs = require('fs');
const path = require('path');

const rulesPath = path.join(__dirname, '..', '..', 'firestore.rules');
const rules = fs.readFileSync(rulesPath, 'utf8');
const transactionBlock = rules.match(
  /^    match \/transactions\/\{[^}]+\} \{([\s\S]*?)\n\s*\}/m,
);

describe('Firestore transaction rules contract', () => {
  test('keeps transaction reads owner-scoped', () => {
    expect(transactionBlock).not.toBeNull();
    expect(transactionBlock[1]).toContain(
      'request.auth.uid == resource.data.userId',
    );
  });

  test('keeps the canonical ledger backend-write-only', () => {
    expect(transactionBlock).not.toBeNull();
    const block = transactionBlock[1];

    expect(block).toContain('allow read: if signedIn()');
    expect(block).toContain('allow write: if false;');
    expect(block).not.toContain('allow create:');
    expect(block).not.toContain('allow update:');
    expect(block).not.toContain('allow delete:');
  });

  test('does not expose a client create path for the ledger', () => {
    expect(transactionBlock).not.toBeNull();
    expect(transactionBlock[1]).not.toContain('request.resource.data.userId');
  });
});

describe('Firestore invoice rules contract', () => {
  const invoiceBlock = rules.match(
    /^      match \/invoices\/\{[^}]+\} \{([\s\S]*?)\n      \}/m,
  );

  test('invoice owners cannot set paid status from the client', () => {
    expect(invoiceBlock).not.toBeNull();
    expect(invoiceBlock[1]).toContain('allow update: if owner(uid)');
    expect(invoiceBlock[1]).not.toContain("'PAID'");
    expect(invoiceBlock[1]).not.toContain("'paidAt'");
  });
});
