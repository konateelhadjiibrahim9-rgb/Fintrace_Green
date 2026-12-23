// Échéancier de documents ouverts, calculé sur les données fournies.
function dateValue(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) throw new Error('Date invalide');
  const date = new Date(value + 'T00:00:00.000Z');
  if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0, 10) !== value) throw new Error('Date invalide');
  return date.getTime();
}

function businessAging(documents, asOf) {
  const today = dateValue(asOf);
  const groups = {};
  for (const kind of ['payable', 'receivable']) {
    groups[kind] = { current: 0, days1to30: 0, days31to60: 0, over60: 0, undated: 0, total: 0 };
  }
  const seen = new Set();
  for (const doc of documents) {
    if (!doc || typeof doc.id !== 'string' || !doc.id.trim() ||
        !Object.hasOwn(groups, doc.kind) || !Number.isSafeInteger(doc.open) || doc.open < 0) {
      throw new Error('Document invalide ou dupliqué');
    }
    const key = `${doc.kind}:${doc.id}`;
    if (seen.has(key)) throw new Error('Document invalide ou dupliqué');
    seen.add(key);
    const days = doc.dueDate == null ? null : Math.round((today - dateValue(doc.dueDate)) / 86400000);
    const bucket = days === null ? 'undated' : days <= 0 ? 'current' :
      days <= 30 ? 'days1to30' : days <= 60 ? 'days31to60' : 'over60';
    const group = groups[doc.kind];
    group[bucket] += doc.open;
    group.total += doc.open;
    if (!Number.isSafeInteger(group.total)) throw new Error('Total hors limites');
  }
  return { asOf, currency: 'XOF', ...groups };
}

module.exports = { businessAging };
