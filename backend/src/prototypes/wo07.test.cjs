const test = require('node:test');
const assert = require('node:assert/strict');
const { cashReport, periodBounds } = require('./wo07');
const fixture = require('./wo07.fixture');

test('bornes mensuelles et annuelles explicites', () => {
  assert.deepEqual(periodBounds('monthly', '2026-12'), { start: '2026-12-01', end: '2027-01-01' });
  assert.deepEqual(periodBounds('annual', '2027'), { start: '2027-01-01', end: '2028-01-01' });
  assert.throws(() => periodBounds('monthly', '2027-13'));
  assert.throws(() => periodBounds('annual', '2027-01'));
});

test('transfert séparé et ouverture reconstruite avant janvier', () => {
  const report = cashReport(fixture, 'monthly', '2027-01');
  assert.deepEqual(report.totals, {
    opening: 540000, income: 0, expense: 310000, transfersIn: 40000, transfersOut: 40000, closing: 230000,
  });
  assert.equal(report.boxes[0].closing, 190000);
  assert.equal(report.boxes[1].closing, 40000);
  assert.equal(report.reconciliation.status, 'balanced');
  assert.equal(cashReport(fixture, 'monthly', '2026-12').totals.closing, 540000);
});

test('année complète, somme des mois et transfert neutre', () => {
  const data = structuredClone(fixture);
  data.coverage = { start: '2026-01-01', end: '2028-01-01', complete: true };
  const annual = cashReport(data, 'annual', '2026');
  const months = Array.from({ length: 12 }, (_, i) => cashReport(data, 'monthly', `2026-${String(i + 1).padStart(2, '0')}`));
  for (const key of ['income', 'expense', 'transfersIn', 'transfersOut']) {
    assert.equal(annual.totals[key], months.reduce((sum, month) => sum + month.totals[key], 0));
  }
  assert.equal(annual.totals.closing, months[11].totals.closing);
  assert.equal(cashReport(data, 'annual', '2027').totals.closing, 230000);
});

test('couverture insuffisante et absence de données explicites', () => {
  const report = cashReport(fixture, 'annual', '2026');
  assert.equal(report.complete, false);
  assert.equal(report.totals, null);
  const data = structuredClone(fixture);
  data.coverage.complete = false;
  assert.equal(cashReport(data, 'monthly', '2027-01').reconciliation, null);
  data.coverage.complete = true;
  data.entries = [];
  data.closingByDate = {};
  assert.equal(cashReport(data, 'monthly', '2027-01').reconciliation.status, 'unavailable');
});

test('écart de clôture et refus des écritures incohérentes', () => {
  const data = structuredClone(fixture);
  data.closingByDate['2027-02-01'].caisse = 190100;
  const report = cashReport(data, 'monthly', '2027-01');
  assert.equal(report.reconciliation.status, 'difference');
  assert.deepEqual(report.reconciliation.differences, [{ cashboxId: 'caisse', difference: 100 }]);
  data.entries.push(data.entries[0]);
  assert.throws(() => cashReport(data, 'monthly', '2027-01'));
  const invalid = structuredClone(fixture);
  invalid.entries[2].targetCashboxId = 'caisse';
  assert.throws(() => cashReport(invalid, 'monthly', '2027-01'));
});

test('dates limites, rapprochement partiel et montants invalides', () => {
  const data = structuredClone(fixture);
  delete data.closingByDate['2027-02-01'].banque;
  assert.equal(cashReport(data, 'monthly', '2027-01').reconciliation.status, 'partial');
  data.entries[0].date = '2026-12-32';
  assert.throws(() => cashReport(data, 'monthly', '2027-01'));
  data.entries[0].date = '2026-12-10';
  data.entries[0].amount = 1.5;
  assert.throws(() => cashReport(data, 'monthly', '2027-01'));
  assert.deepEqual(periodBounds('monthly', '2028-02'), { start: '2028-02-01', end: '2028-03-01' });
});
