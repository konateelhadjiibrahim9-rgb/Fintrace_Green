const test = require('node:test');
const assert = require('node:assert/strict');
const { cashComparison } = require('./cashComparison');

const source = {
  currency: 'XOF',
  coverage: { start: '2026-11-01', end: '2027-01-01', complete: true },
  boxes: [{ id: 'A', opening: 100 }],
  entries: [
    { id: '1', cashboxId: 'A', type: 'income', date: '2026-11-10', amount: 20 },
    { id: '2', cashboxId: 'A', type: 'expense', date: '2026-12-10', amount: 10 },
  ],
};
test('écarts entre mois', () => {
  const result = cashComparison(source, 'monthly', '2026-12', '2026-11');
  assert.equal(result.complete, true);
  assert.equal(result.changes.income, -20);
  assert.equal(result.changes.expense, 10);
  assert.equal(result.changes.closing, -10);
});
test('période sans couverture', () => {
  const result = cashComparison(source, 'monthly', '2026-12', '2026-10');
  assert.equal(result.complete, false);
  assert.equal(result.changes, null);
});