const test = require('node:test');
const assert = require('node:assert/strict');
const { compareDemoPeriods } = require('./offerComparison');

test('comparaison annuelle de démonstration', () => {
  const result = compareDemoPeriods('premium-monthly-demo', 'premium-yearly-demo');
  assert.equal(result.demoOnly, true);
  assert.equal(result.monthlyAmount, 2500);
  assert.equal(result.annualizedMonthlyAmount, 30000);
  assert.equal(result.yearlyAmount, 25000);
  assert.equal(result.yearlySavings, 5000);
});
test('offres indisponibles refusées', () => {
  assert.throws(() => compareDemoPeriods('business-monthly-demo', 'premium-yearly-demo'));
  assert.throws(() => compareDemoPeriods('unknown', 'premium-yearly-demo'));
});
