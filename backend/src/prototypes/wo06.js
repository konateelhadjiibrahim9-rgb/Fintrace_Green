// Prototype en mémoire. Les conventions comptables restent à valider.
const clone = (value) => structuredClone(value);

function integer(value, label, minimum = 0) {
  if (!Number.isSafeInteger(value) || value < minimum) {
    throw new Error(`${label} doit être un entier sûr >= ${minimum}`);
  }
  return value;
}

function identifier(value) {
  if (typeof value !== 'string' || !value.trim()) throw new Error('Identifiant requis');
  return value;
}

function safeNumber(value) {
  return integer(Number(value), 'Résultat');
}

function roundedRatio(numerator, denominator) {
  const n = BigInt(numerator);
  const d = BigInt(denominator);
  return safeNumber((2n * n + d) / (2n * d));
}

function monthIndex(month) {
  if (typeof month !== 'string' || !/^\d{4}-(0[1-9]|1[0-2])$/.test(month)) {
    throw new Error('Mois attendu au format AAAA-MM');
  }
  const [year, number] = month.split('-').map(Number);
  return year * 12 + number - 1;
}

class BusinessPrototype {
  constructor() {
    this.state = {
      stock: new Map(), assets: new Map(), documents: new Map(),
      cash: new Map(), events: [], commands: new Map(),
    };
  }

  execute(key, command) {
    identifier(key);
    if (!command || typeof command !== 'object' || Array.isArray(command) ||
        Object.values(command).some(value => !['string', 'number'].includes(typeof value))) {
      throw new Error('Commande invalide');
    }
    const fingerprint = JSON.stringify(Object.entries(command).sort(([a], [b]) => a.localeCompare(b)));
    const previous = this.state.commands.get(key);
    if (previous) {
      if (previous.fingerprint !== fingerprint) throw new Error('Clé déjà utilisée pour une autre commande');
      return clone(previous.result);
    }
    const next = clone(this.state);
    const lines = [];
    const changes = [];
    const line = (account, debit, credit) => lines.push({ account, debit, credit });
    const change = (kind, id, quantity = 0, value = 0) => changes.push({ kind, id, quantity, value });
    const id = identifier(command.id);
    const amount = () => integer(command.amount, 'Montant', 1);
    const quantity = () => integer(command.quantity, 'Quantité', 1);
    let result;

    switch (command.type) {
      case 'openCash': {
        if (next.cash.has(id)) throw new Error('Caisse existante');
        const value = integer(command.amount, 'Solde initial');
        next.cash.set(id, value);
        change('cash', id, 0, value);
        if (value) { line('Caisse', value, 0); line('Ouverture', 0, value); }
        result = { balance: value };
        break;
      }
      case 'receive': {
        const q = quantity();
        const value = safeNumber(BigInt(q) * BigInt(integer(command.unitCost, 'Coût unitaire', 1)));
        const item = next.stock.get(id) || { quantity: 0, value: 0 };
        item.quantity = safeNumber(BigInt(item.quantity) + BigInt(q));
        item.value = safeNumber(BigInt(item.value) + BigInt(value));
        next.stock.set(id, item);
        change('stock', id, q, value);
        line('Stock', value, 0); line('Réceptions à facturer', 0, value);
        result = clone(item);
        break;
      }
      case 'issue': {
        const q = quantity();
        const item = next.stock.get(id);
        if (!item || q > item.quantity) throw new Error('Stock insuffisant');
        const value = q === item.quantity ? item.value :
          roundedRatio(BigInt(item.value) * BigInt(q), item.quantity);
        item.quantity -= q;
        item.value -= value;
        change('stock', id, -q, -value);
        line('Coût des ventes', value, 0); line('Stock', 0, value);
        result = { ...item, issuedValue: value };
        break;
      }
      case 'openAsset': {
        if (next.assets.has(id)) throw new Error('Actif existant');
        const cost = amount();
        const residual = integer(command.residual, 'Valeur résiduelle');
        const months = integer(command.months, 'Durée', 1);
        const firstMonth = monthIndex(command.firstMonth);
        if (residual > cost) throw new Error('Valeur résiduelle supérieure au coût');
        const asset = { cost, residual, months, firstMonth, postedMonths: 0, depreciation: 0 };
        next.assets.set(id, asset);
        change('asset', id, 0, cost);
        line('Immobilisations', cost, 0); line('Ouverture', 0, cost);
        result = clone(asset);
        break;
      }
      case 'depreciate': {
        const asset = next.assets.get(id);
        if (!asset) throw new Error('Actif inconnu');
        const month = monthIndex(command.month);
        if (month !== asset.firstMonth + asset.postedMonths || asset.postedMonths >= asset.months) {
          throw new Error('Mois hors échéancier ou déjà confirmé');
        }
        const base = asset.cost - asset.residual;
        const nextTotal = roundedRatio(BigInt(base) * BigInt(asset.postedMonths + 1), asset.months);
        const value = nextTotal - asset.depreciation;
        asset.depreciation = nextTotal;
        asset.postedMonths++;
        change('asset', id, 0, -value);
        line('Dotation', value, 0); line('Amortissements cumulés', 0, value);
        result = { depreciation: value, netValue: asset.cost - nextTotal };
        break;
      }
      case 'invoice': {
        if (next.documents.has(id)) throw new Error('Document existant');
        if (!['payable', 'receivable'].includes(command.kind)) throw new Error('Type de document invalide');
        const value = amount();
        const doc = { kind: command.kind, original: value, open: value };
        next.documents.set(id, doc);
        change('document', id, 0, value);
        if (doc.kind === 'payable') {
          line('Charge', value, 0); line('Dette fournisseur', 0, value);
        } else {
          line('Créance client', value, 0); line('Produit', 0, value);
        }
        result = clone(doc);
        break;
      }
      case 'settle': {
        const doc = next.documents.get(id);
        const cashId = identifier(command.cashId);
        const balance = next.cash.get(cashId);
        const value = amount();
        if (!doc || balance === undefined || value > doc.open) throw new Error('Règlement invalide');
        if (doc.kind === 'payable' && value > balance) throw new Error('Caisse insuffisante');
        const delta = doc.kind === 'payable' ? -value : value;
        const updatedBalance = safeNumber(BigInt(balance) + BigInt(delta));
        next.cash.set(cashId, updatedBalance);
        doc.open -= value;
        change('document', id, 0, -value);
        change('cash', cashId, 0, delta);
        if (doc.kind === 'payable') {
          line('Dette fournisseur', value, 0); line('Caisse', 0, value);
        } else {
          line('Caisse', value, 0); line('Créance client', 0, value);
        }
        result = { open: doc.open, cashBalance: updatedBalance };
        break;
      }
      default: throw new Error('Commande inconnue');
    }
    next.events.push({ key, type: command.type, lines, changes });
    next.commands.set(key, { fingerprint, result: clone(result) });
    this.state = next;
    return clone(result);
  }

  reconcile() {
    const rebuilt = { stock: new Map(), asset: new Map(), document: new Map(), cash: new Map() };
    const differences = [];
    for (const event of this.state.events) {
      let debit = 0n;
      let credit = 0n;
      for (const line of event.lines) {
        debit += BigInt(line.debit);
        credit += BigInt(line.credit);
      }
      if (debit !== credit) differences.push({ event: event.key, kind: 'écriture', debit: String(debit), credit: String(credit) });
      for (const change of event.changes) {
        const previous = rebuilt[change.kind].get(change.id) || { quantity: 0, value: 0 };
        rebuilt[change.kind].set(change.id, {
          quantity: previous.quantity + change.quantity, value: previous.value + change.value,
        });
      }
    }
    const compare = (kind, id, quantity, value) => {
      const expected = rebuilt[kind].get(id) || { quantity: 0, value: 0 };
      if (expected.quantity !== quantity || expected.value !== value) {
        differences.push({ kind, id, expected, actual: { quantity, value } });
      }
    };
    for (const [id, item] of this.state.stock) compare('stock', id, item.quantity, item.value);
    for (const [id, asset] of this.state.assets) compare('asset', id, 0, asset.cost - asset.depreciation);
    for (const [id, doc] of this.state.documents) compare('document', id, 0, doc.open);
    for (const [id, balance] of this.state.cash) compare('cash', id, 0, balance);
    const caches = { stock: this.state.stock, asset: this.state.assets, document: this.state.documents, cash: this.state.cash };
    for (const [kind, records] of Object.entries(rebuilt)) {
      for (const id of records.keys()) {
        if (!caches[kind].has(id)) differences.push({ kind, id, expected: records.get(id), actual: null });
      }
    }
    return differences;
  }
}

module.exports = { BusinessPrototype };
