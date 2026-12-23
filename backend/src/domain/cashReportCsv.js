// Export de démonstration à partir du rapport de trésorerie fictif WO-07.
function csvCell(value) {
  const text = String(value ?? '');
  return /[;"\r\n]/.test(text) ? '"' + text.replace(/"/g, '""') + '"' : text;
}

function cashReportCsv(report) {
  if (!report || !report.complete || !report.totals || !Array.isArray(report.boxes)) {
    throw new Error('Rapport complet requis');
  }
  const fields = ['opening', 'income', 'expense', 'transfersIn', 'transfersOut', 'closing'];
  const rows = [
    ['DÉMONSTRATION — données fictives, ne constitue pas un état comptable'],
    ['Période', report.period],
    ['Début inclus', report.start],
    ['Fin exclue', report.end],
    ['Devise', report.currency],
    ['Fuseau', report.timezone],
    ['Caisse', 'Ouverture', 'Entrées', 'Sorties', 'Transferts entrants', 'Transferts sortants', 'Clôture'],
    ...report.boxes.map(box => [box.id, ...fields.map(field => box[field])]),
    ['Total', ...fields.map(field => report.totals[field])],
  ];
  return rows.map(row => row.map(csvCell).join(';')).join('\r\n') + '\r\n';
}

module.exports = { cashReportCsv };
