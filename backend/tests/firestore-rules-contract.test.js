const fs = require('fs');
const path = require('path');

const rulesPath = path.join(__dirname, '..', '..', 'firestore.rules');
const rules = fs.readFileSync(rulesPath, 'utf8');
const transactionBlock = rules.match(
  /match \/transactions\/\{transactionId\} \{([\s\S]*?)\n\s*\}\s*\n\s*\/\/ AI Insights/,
);

describe('Firestore transaction rules contract', () => {
  test('keeps transaction reads owner-scoped', () => {
    expect(transactionBlock).not.toBeNull();
    expect(transactionBlock[1]).toContain(
      'request.auth.uid == resource.data.userId',
    );
  });

  test('rejects create-marker rewrites without allowing missing-document reads', () => {
    expect(transactionBlock).not.toBeNull();
    const block = transactionBlock[1];

    expect(block).toContain(
      "!request.resource.data.keys().hasAny(['_fintraceCreateAttempt'])",
    );
    expect(block).not.toMatch(/!exists\s*\(/);
  });

  test('keeps transaction creation bound to the authenticated owner', () => {
    expect(transactionBlock).not.toBeNull();
    expect(transactionBlock[1]).toContain(
      'request.auth.uid == request.resource.data.userId',
    );
  });
});
