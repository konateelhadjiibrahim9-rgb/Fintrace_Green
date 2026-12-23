const { cashReport } = require('../prototypes/wo07');

// Compare deux périodes couvertes par la même source.
function cashComparison(dataset, kind, currentPeriod, previousPeriod) {
  const current = cashReport(dataset, kind, currentPeriod);
  const previous = cashReport(dataset, kind, previousPeriod);
  if (!current.complete || !previous.complete) {
    return { complete: false, current, previous, changes: null };
  }
  const changes = {};
  for (const field of ['opening', 'income', 'expense', 'transfersIn', 'transfersOut', 'closing']) {
    const value = BigInt(current.totals[field]) - BigInt(previous.totals[field]);
    const number = Number(value);
    if (!Number.isSafeInteger(number)) throw new Error('Écart hors limites');
    changes[field] = number;
  }
  return { complete: true, current, previous, changes };
}

module.exports = { cashComparison };