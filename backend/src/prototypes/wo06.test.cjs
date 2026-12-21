const test = require('node:test');
const assert = require('node:assert/strict');
const { BusinessPrototype } = require('./wo06');

test('stock au coût moyen mobile et sortie totale', () => {
  const model = new BusinessPrototype();
  model.execute('r1', { type: 'receive', id: 'article', quantity: 10, unitCost: 1000 });
  model.execute('r2', { type: 'receive', id: 'article', quantity: 10, unitCost: 1400 });
  const command = { type: 'issue', id: 'article', quantity: 5 };
  const result = model.execute('s1', command);
  assert.deepEqual(result, { quantity: 15, value: 18000, issuedValue: 6000 });
  assert.deepEqual(model.execute('s1', command), result);
  assert.throws(() => model.execute('s1', { ...command, quantity: 6 }));
  assert.throws(() => model.execute('s2', { ...command, quantity: 16 }));
  assert.equal(model.execute('s3', { ...command, quantity: 15 }).value, 0);
  assert.deepEqual(model.reconcile(), []);
});

test('arrondi des sorties et absence de reliquat', () => {
  const model = new BusinessPrototype();
  model.execute('r1', { type: 'receive', id: 'article', quantity: 1, unitCost: 1 });
  model.execute('r2', { type: 'receive', id: 'article', quantity: 1, unitCost: 2 });
  assert.equal(model.execute('s1', { type: 'issue', id: 'article', quantity: 1 }).issuedValue, 2);
  assert.equal(model.execute('s2', { type: 'issue', id: 'article', quantity: 1 }).issuedValue, 1);
  assert.deepEqual(model.reconcile(), []);
});

test('dettes et créances réglées sans doubler charges et produits', () => {
  const model = new BusinessPrototype();
  model.execute('c', { type: 'openCash', id: 'caisse', amount: 20000 });
  model.execute('p', { type: 'invoice', id: 'dette', kind: 'payable', amount: 12000 });
  model.execute('r', { type: 'invoice', id: 'creance', kind: 'receivable', amount: 9000 });
  assert.deepEqual(model.execute('p1', { type: 'settle', id: 'dette', cashId: 'caisse', amount: 5000 }),
    { open: 7000, cashBalance: 15000 });
  assert.deepEqual(model.execute('r1', { type: 'settle', id: 'creance', cashId: 'caisse', amount: 4000 }),
    { open: 5000, cashBalance: 19000 });
  assert.throws(() => model.execute('over', { type: 'settle', id: 'dette', cashId: 'caisse', amount: 7001 }));
  assert.deepEqual(model.reconcile(), []);
  const settlement = model.state.events.find(event => event.key === 'p1');
  assert.deepEqual(settlement.lines.map(line => line.account), ['Dette fournisseur', 'Caisse']);
});

test('amortissement linéaire mensuel et dernier arrondi', () => {
  const model = new BusinessPrototype();
  model.execute('a', { type: 'openAsset', id: 'actif', amount: 120000, residual: 12000, months: 36, firstMonth: '2027-01' });
  assert.deepEqual(model.execute('m1', { type: 'depreciate', id: 'actif', month: '2027-01' }),
    { depreciation: 3000, netValue: 117000 });
  assert.deepEqual(model.execute('m2', { type: 'depreciate', id: 'actif', month: '2027-02' }),
    { depreciation: 3000, netValue: 114000 });
  assert.throws(() => model.execute('duplicate', { type: 'depreciate', id: 'actif', month: '2027-02' }));
  model.execute('b', { type: 'openAsset', id: 'arrondi', amount: 10, residual: 0, months: 3, firstMonth: '2027-01' });
  for (const month of ['2027-01', '2027-02', '2027-03']) {
    model.execute(month, { type: 'depreciate', id: 'arrondi', month });
  }
  assert.equal(model.state.assets.get('arrondi').depreciation, 10);
  assert.deepEqual(model.reconcile(), []);
});

test('rapprochement signale un écart de cache et une écriture déséquilibrée', () => {
  const model = new BusinessPrototype();
  model.execute('r', { type: 'receive', id: 'article', quantity: 2, unitCost: 100 });
  model.state.stock.get('article').value = 199;
  model.state.events[0].lines[0].debit = 199;
  assert.deepEqual(model.reconcile().map(difference => difference.kind), ['écriture', 'stock']);
  model.state.stock.delete('article');
  assert.ok(model.reconcile().some(difference => difference.actual === null));
});
