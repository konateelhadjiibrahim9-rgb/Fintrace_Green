const { cashReport } = require('./wo07');
const fixture = require('./wo07.fixture');

for (const [kind, period] of [['monthly', '2027-01'], ['annual', '2026']]) {
  console.log(JSON.stringify(cashReport(fixture, kind, period), null, 2));
}
// Scénario distinct, avec ouverture connue et absence de flux avant décembre.
const fullYear = structuredClone(fixture);
fullYear.coverage.start = '2026-01-01';
console.log('Année complète', JSON.stringify(cashReport(fullYear, 'annual', '2026'), null, 2));
const altered = structuredClone(fixture);
altered.closingByDate['2027-02-01'].caisse += 100;
console.log('Écart fictif', JSON.stringify(cashReport(altered, 'monthly', '2027-01').reconciliation));
