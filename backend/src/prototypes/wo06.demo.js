const { BusinessPrototype } = require('./wo06');

const model = new BusinessPrototype();
const run = (key, command) => model.execute(key, command);

run('cash', { type: 'openCash', id: 'caisse-fictive', amount: 20000 });
run('r1', { type: 'receive', id: 'article-fictif', quantity: 10, unitCost: 1000 });
run('r2', { type: 'receive', id: 'article-fictif', quantity: 10, unitCost: 1400 });
const issue = run('s1', { type: 'issue', id: 'article-fictif', quantity: 5 });
run('asset', { type: 'openAsset', id: 'actif-fictif', amount: 120000, residual: 12000, months: 36, firstMonth: '2027-01' });
run('m1', { type: 'depreciate', id: 'actif-fictif', month: '2027-01' });
const asset = run('m2', { type: 'depreciate', id: 'actif-fictif', month: '2027-02' });
run('p', { type: 'invoice', id: 'dette-fictive', kind: 'payable', amount: 12000 });
run('r', { type: 'invoice', id: 'creance-fictive', kind: 'receivable', amount: 9000 });
run('p1', { type: 'settle', id: 'dette-fictive', cashId: 'caisse-fictive', amount: 5000 });
run('r1-paiement', { type: 'settle', id: 'creance-fictive', cashId: 'caisse-fictive', amount: 4000 });

console.log(JSON.stringify({
  stock: issue,
  asset,
  debt: model.state.documents.get('dette-fictive').open,
  receivable: model.state.documents.get('creance-fictive').open,
  cash: model.state.cash.get('caisse-fictive'),
  reconciliation: model.reconcile(),
}, null, 2));

// Écart volontaire dans le cache de la démonstration uniquement.
model.state.stock.get('article-fictif').value -= 1;
console.log('Écart fictif :', JSON.stringify(model.reconcile()));
