const test = require('node:test');
const assert = require('node:assert/strict');
const { businessAging } = require('./businessAging');

test('échéances séparées par nature et retard', () => {
  const result = businessAging([
    { id: '1', kind: 'payable', open: 100, dueDate: '2026-12-01' },
    { id: '2', kind: 'payable', open: 200, dueDate: '2026-12-31' },
    { id: '3', kind: 'receivable', open: 50 },
  ], '2026-12-31');
  assert.equal(result.payable.days1to30, 100);
  assert.equal(result.payable.current, 200);
  assert.equal(result.payable.total, 300);
  assert.equal(result.receivable.undated, 50);
});
test('dates et doublons refusés', () => {
  const doc = { id: '1', kind: 'payable', open: 1, dueDate: '2026-02-30' };
  assert.throws(() => businessAging([doc], '2026-12-31'));
  doc.dueDate = null;
  assert.throws(() => businessAging([doc, doc], '2026-12-31'));
});

test('même identifiant permis dans les collections dettes et créances', () => {
  const result = businessAging([
    { id: 'invoice-1', kind: 'payable', open: 100, dueDate: '2026-12-31' },
    { id: 'invoice-1', kind: 'receivable', open: 200, dueDate: '2026-12-31' },
  ], '2026-12-31');
  assert.equal(result.payable.total, 100);
  assert.equal(result.receivable.total, 200);
});
