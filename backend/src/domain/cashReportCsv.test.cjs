const test = require('node:test');
const assert = require('node:assert/strict');
const { cashReport } = require('../prototypes/wo07');
const { cashReportCsv } = require('./cashReportCsv');

test('export de démonstration sans recalcul des totaux', () => {
  const report = cashReport({
    currency: 'XOF', coverage: { start: '2026-12-01', end: '2027-01-01', complete: true },
    boxes: [{ id: 'Caisse; A', opening: 100 }], entries: [],
  }, 'monthly', '2026-12');
  const csv = cashReportCsv(report);
  assert.match(csv, /^DÉMONSTRATION — données fictives, ne constitue pas un état comptable\r\n/);
  assert.match(csv, /"Caisse; A";100;0;0;0;0;100/);
  assert.match(csv, /Total;100;0;0;0;0;100/);
  assert.match(csv, /Début inclus;2026-12-01\r\nFin exclue;2027-01-01/);
  assert.match(csv, /Devise;XOF\r\nFuseau;Africa\/Abidjan/);
  assert.throws(() => cashReportCsv({ complete: false }));
});
