// Rapport de trésorerie en mémoire sur données fictives.
function civilDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value) ||
      value < '0001-01-01' || value > '9999-12-31') throw new Error('Date civile invalide');
  const parsed = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
    throw new Error('Date civile invalide');
  }
  return value;
}

function periodBounds(kind, period) {
  const pattern = kind === 'monthly' ? /^(\d{4})-(0[1-9]|1[0-2])$/ :
    kind === 'annual' ? /^(\d{4})$/ : null;
  const match = pattern && typeof period === 'string' && period.match(pattern);
  if (!match) throw new Error('Période invalide');
  const year = Number(match[1]);
  if (year < 1 || year > 9998) throw new Error('Année hors limites');
  const month = kind === 'monthly' ? Number(match[2]) : 1;
  const nextYear = kind === 'annual' || month === 12 ? year + 1 : year;
  const nextMonth = kind === 'annual' || month === 12 ? 1 : month + 1;
  const date = (y, m) => `${String(y).padStart(4, '0')}-${String(m).padStart(2, '0')}-01`;
  return { start: date(year, month), end: date(nextYear, nextMonth) };
}

function amount(value, positive = false) {
  if (!Number.isSafeInteger(value) || value < (positive ? 1 : 0)) {
    throw new Error('Montant XOF entier invalide');
  }
  return BigInt(value);
}

function number(value) {
  const result = Number(value);
  if (!Number.isSafeInteger(result)) throw new Error('Total XOF hors limites');
  return result;
}

function id(value) {
  if (typeof value !== 'string' || !value.trim()) throw new Error('Identifiant requis');
  return value;
}

function cashReport(dataset, kind, period) {
  const { start, end } = periodBounds(kind, period);
  const coverage = dataset.coverage;
  const coverageStart = civilDate(coverage.start);
  const coverageEnd = civilDate(coverage.end);
  if (coverageStart >= coverageEnd || typeof coverage.complete !== 'boolean' || dataset.currency !== 'XOF') {
    throw new Error('Couverture ou devise invalide');
  }
  const metadata = { kind, period, start, end, timezone: 'Africa/Abidjan', currency: 'XOF' };
  if (!coverage.complete || coverageStart > start || coverageEnd < end) {
    return { ...metadata, complete: false, reason: 'Sources insuffisantes pour la période', boxes: null, totals: null, reconciliation: null };
  }

  const boxes = new Map();
  for (const box of dataset.boxes) {
    const key = id(box.id);
    if (boxes.has(key)) throw new Error('Caisse en double');
    boxes.set(key, { opening: amount(box.opening), income: 0n, expense: 0n, transfersIn: 0n, transfersOut: 0n });
  }
  const seen = new Set();
  for (const entry of dataset.entries) {
    const key = id(entry.id);
    const date = civilDate(entry.date);
    if (seen.has(key) || date < coverageStart || date >= coverageEnd) throw new Error('Écriture dupliquée ou hors couverture');
    seen.add(key);
    const source = boxes.get(entry.cashboxId);
    const value = amount(entry.amount, true);
    if (!source || !['income', 'expense', 'transfer'].includes(entry.type)) throw new Error('Écriture invalide');
    const target = entry.type === 'transfer' ? boxes.get(entry.targetCashboxId) : null;
    if (entry.type === 'transfer' && (!target || target === source)) throw new Error('Transfert invalide');
    if (date >= end) continue;
    if (date < start) {
      source.opening += entry.type === 'income' ? value : -value;
      if (target) target.opening += value;
    } else if (entry.type === 'income') source.income += value;
    else if (entry.type === 'expense') source.expense += value;
    else {
      source.transfersOut += value;
      target.transfersIn += value;
    }
  }
  const totals = { opening: 0n, income: 0n, expense: 0n, transfersIn: 0n, transfersOut: 0n, closing: 0n };
  const differences = [];
  const rows = [];
  const recorded = dataset.closingByDate?.[end];
  for (const [key, box] of boxes) {
    const closing = box.opening + box.income - box.expense + box.transfersIn - box.transfersOut;
    const values = { ...box, closing };
    for (const field of Object.keys(totals)) totals[field] += values[field];
    const row = { id: key, ...Object.fromEntries(Object.entries(values).map(([field, value]) => [field, number(value)])) };
    rows.push(row);
    if (recorded && Object.hasOwn(recorded, key)) {
      const difference = amount(recorded[key]) - closing;
      if (difference !== 0n) differences.push({ cashboxId: key, difference: number(difference) });
    }
  }
  const checked = recorded ? [...boxes.keys()].filter(key => Object.hasOwn(recorded, key)).length : 0;
  return {
    ...metadata, complete: true, boxes: rows,
    totals: Object.fromEntries(Object.entries(totals).map(([field, value]) => [field, number(value)])),
    reconciliation: { status: checked === 0 ? 'unavailable' : checked < boxes.size ? 'partial' : differences.length ? 'difference' : 'balanced', checked, differences },
  };
}

module.exports = { cashReport, periodBounds };
