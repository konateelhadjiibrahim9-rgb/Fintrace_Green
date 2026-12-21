// Données entièrement fictives, ouverture au début du 1er décembre 2026.
module.exports = {
  currency: 'XOF',
  coverage: { start: '2026-12-01', end: '2027-02-01', complete: true },
  boxes: [{ id: 'caisse', opening: 500000 }, { id: 'banque', opening: 0 }],
  entries: [
    { id: 'vente', date: '2026-12-10', type: 'income', cashboxId: 'caisse', amount: 40000 },
    { id: 'paie', date: '2027-01-03', type: 'expense', cashboxId: 'caisse', amount: 310000 },
    { id: 'transfert', date: '2027-01-05', type: 'transfer', cashboxId: 'caisse', targetCashboxId: 'banque', amount: 40000 },
  ],
  closingByDate: { '2027-02-01': { caisse: 190000, banque: 40000 } },
};
