const crypto = require('crypto');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const businessService = require('./business.service');
const { cashComparison } = require('../domain/cashComparison');
const { periodBounds } = require('../prototypes/wo07');

const CASHBOX_TYPES = Object.freeze(['cash', 'bank', 'mobile_money']);
const MOBILE_MONEY_PROVIDERS = Object.freeze(['orangeMoney', 'mtnMobileMoney', 'wave', 'moovMoney']);
const MAX_AMOUNT = Number.MAX_SAFE_INTEGER;
const MAX_RANGE_MS = 366 * 24 * 60 * 60 * 1000;
const MAX_RANGE_ENTRIES = 2000;
const REPORT_READ_PAGE_SIZE = 500;
const REPORT_READ_MAX_DOCUMENTS = 10000;

function fail(message, code, statusCode = 400) {
  throw new AppError(message, statusCode, code);
}

function amount(value, field = 'montant') {
  const parsed = typeof value === 'number'
    ? value
    : typeof value === 'string' && /^\d+$/.test(value.trim())
      ? Number(value.trim())
      : Number.NaN;
  if (!Number.isSafeInteger(parsed) || parsed < 0 || parsed > MAX_AMOUNT) {
    fail(`${field} doit être un montant entier positif en F CFA.`, 'INVALID_CFA_AMOUNT');
  }
  return parsed;
}

function validateCashboxInput(input = {}) {
  const name = typeof input.name === 'string' ? input.name.trim() : '';
  const type = typeof input.type === 'string' ? input.type.trim().toLowerCase() : '';
  const provider = input.provider == null || input.provider === '' ? null : input.provider;
  if (name.length < 2 || name.length > 80) fail('Le nom de caisse doit contenir entre 2 et 80 caractères.', 'INVALID_CASHBOX_NAME');
  if (!CASHBOX_TYPES.includes(type)) fail('Type de caisse invalide.', 'INVALID_CASHBOX_TYPE');
  if (type === 'mobile_money' && !MOBILE_MONEY_PROVIDERS.includes(provider)) {
    fail('Opérateur Mobile Money invalide.', 'INVALID_CASHBOX_PROVIDER');
  }
  if (type !== 'mobile_money' && provider !== null) {
    fail('Un opérateur ne peut être associé qu’à une caisse Mobile Money.', 'INVALID_CASHBOX_PROVIDER');
  }
  return {
    name,
    type,
    provider,
    openingBalance: amount(input.openingBalance ?? 0, 'Le solde initial'),
  };
}

function validateCashboxUpdate(input = {}) {
  const result = {};
  if (input.name !== undefined) {
    if (typeof input.name !== 'string' || input.name.trim().length < 2 || input.name.trim().length > 80) {
      fail('Le nom de caisse doit contenir entre 2 et 80 caractères.', 'INVALID_CASHBOX_NAME');
    }
    result.name = input.name.trim();
  }
  if (input.status !== undefined) {
    if (!['active', 'archived'].includes(input.status)) fail('Statut de caisse invalide.', 'INVALID_CASHBOX_STATUS');
    result.status = input.status;
  }
  if (Object.keys(result).length === 0) fail('Aucun champ modifiable fourni.', 'EMPTY_CASHBOX_UPDATE');
  return result;
}

function validateJournalInput(input = {}) {
  const entryType = typeof input.entryType === 'string' ? input.entryType.trim().toLowerCase() : '';
  if (!['income', 'expense', 'transfer'].includes(entryType)) fail('Sens d’écriture invalide.', 'INVALID_JOURNAL_TYPE');
  const cashboxId = typeof input.cashboxId === 'string' ? input.cashboxId.trim() : '';
  const targetCashboxId = typeof input.targetCashboxId === 'string' ? input.targetCashboxId.trim() : null;
  if (!cashboxId || cashboxId.length > 128) fail('Caisse source invalide.', 'INVALID_CASHBOX_ID');
  if (entryType === 'transfer') {
    if (!targetCashboxId || targetCashboxId.length > 128 || targetCashboxId === cashboxId) {
      fail('La caisse destinataire du transfert doit être différente de la caisse source.', 'INVALID_TRANSFER_TARGET');
    }
  } else if (targetCashboxId) {
    fail('Une entrée ou sortie ne peut pas définir de caisse destinataire.', 'UNEXPECTED_TRANSFER_TARGET');
  }
  const category = entryType === 'transfer'
    ? 'internal_transfer'
    : (typeof input.category === 'string' ? input.category.trim() : '');
  if (entryType !== 'transfer' && (category.length < 2 || category.length > 80 || category === 'internal_transfer')) {
    fail('Catégorie invalide.', 'INVALID_JOURNAL_CATEGORY');
  }
  if (input.description != null && typeof input.description !== 'string') fail('Description invalide.', 'INVALID_JOURNAL_DESCRIPTION');
  const description = typeof input.description === 'string' ? input.description.trim() : '';
  if (description.length > 300) fail('Description trop longue.', 'INVALID_JOURNAL_DESCRIPTION');
  const entryDate = input.date == null ? null : new Date(input.date);
  if (!entryDate || Number.isNaN(entryDate.getTime())) fail('Date d’écriture invalide.', 'INVALID_JOURNAL_DATE');
  const entryAmount = amount(input.amount);
  if (entryAmount === 0) fail('Une écriture doit avoir un montant supérieur à zéro.', 'INVALID_CFA_AMOUNT');
  return {
    entryType,
    cashboxId,
    targetCashboxId: entryType === 'transfer' ? targetCashboxId : null,
    amount: entryAmount,
    category,
    description,
    date: entryDate,
  };
}

function validateIdempotencyKey(key) {
  if (typeof key !== 'string' || !/^[A-Za-z0-9._:-]{8,128}$/.test(key)) {
    fail('L’en-tête Idempotency-Key est requis et doit contenir entre 8 et 128 caractères valides.', 'IDEMPOTENCY_KEY_REQUIRED');
  }
  return key;
}

function parseDateRange(startDate, endDate) {
  const start = new Date(startDate);
  const end = new Date(endDate);
  if (!startDate || !endDate || Number.isNaN(start.getTime()) || Number.isNaN(end.getTime()) || start > end) {
    fail('Période invalide : fournissez des dates de début et de fin cohérentes.', 'INVALID_DATE_RANGE');
  }
  if (end.getTime() - start.getTime() > MAX_RANGE_MS) {
    fail('La période ne peut pas dépasser 366 jours.', 'DATE_RANGE_TOO_LARGE');
  }
  return { start, end };
}

function toIso(value) {
  if (value instanceof Date) return value.toISOString();
  if (value && typeof value.toDate === 'function') return value.toDate().toISOString();
  return value == null ? null : new Date(value).toISOString();
}

function serializeCashbox(data, id) {
  return {
    id,
    ...data,
    currency: 'XOF',
    createdAt: toIso(data.createdAt),
    updatedAt: toIso(data.updatedAt),
  };
}

function serializeEntry(data, id) {
  return {
    id,
    ...data,
    date: toIso(data.date),
    createdAt: toIso(data.createdAt),
    currency: 'XOF',
  };
}

class BusinessLedgerService {
  constructor({ dbProvider = getDb, authorize = (uid, businessId, permission) => businessService.requirePermission(uid, businessId, permission), clock = () => new Date() } = {}) {
    this.dbProvider = dbProvider;
    this.authorize = authorize;
    this.clock = clock;
  }

  async listCashboxes(uid, businessId) {
    await this.authorize(uid, businessId, 'read');
    const snapshot = await this.dbProvider().collection('businesses').doc(businessId)
      .collection('cashboxes').orderBy('createdAt', 'asc').get();
    return snapshot.docs.map((doc) => serializeCashbox(doc.data(), doc.id));
  }

  async createCashbox(uid, businessId, input) {
    await this.authorize(uid, businessId, 'cashbox:manage');
    const data = validateCashboxInput(input);
    const db = this.dbProvider();
    const now = this.clock();
    const ref = db.collection('businesses').doc(businessId).collection('cashboxes').doc();
    const record = {
      businessId,
      ...data,
      currency: 'XOF',
      currentBalance: data.openingBalance,
      totalIncome: 0,
      totalExpense: 0,
      transfersIn: 0,
      transfersOut: 0,
      status: 'active',
      createdBy: uid,
      createdAt: now,
      updatedAt: now,
    };
    await ref.create(record);
    return serializeCashbox(record, ref.id);
  }

  async updateCashbox(uid, businessId, cashboxId, input) {
    await this.authorize(uid, businessId, 'cashbox:manage');
    const patch = validateCashboxUpdate(input);
    const db = this.dbProvider();
    const ref = db.collection('businesses').doc(businessId).collection('cashboxes').doc(cashboxId);
    const snapshot = await ref.get();
    if (!snapshot.exists) fail('Caisse introuvable.', 'CASHBOX_NOT_FOUND', 404);
    const data = { ...snapshot.data(), ...patch, updatedAt: this.clock() };
    await ref.update({ ...patch, updatedAt: data.updatedAt });
    return serializeCashbox(data, cashboxId);
  }

  async createJournalEntry(uid, businessId, input, rawIdempotencyKey) {
    await this.authorize(uid, businessId, 'journal:write');
    const payload = validateJournalInput(input);
    const key = validateIdempotencyKey(rawIdempotencyKey);
    const keyHash = crypto.createHash('sha256').update(key).digest('hex');
    const fingerprint = crypto.createHash('sha256').update(JSON.stringify({
      ...payload,
      date: payload.date.toISOString(),
    })).digest('hex');
    const db = this.dbProvider();
    const businessRef = db.collection('businesses').doc(businessId);
    const sourceRef = businessRef.collection('cashboxes').doc(payload.cashboxId);
    const targetRef = payload.entryType === 'transfer'
      ? businessRef.collection('cashboxes').doc(payload.targetCashboxId)
      : null;
    const idemRef = businessRef.collection('journalIdempotency').doc(keyHash);
    const entryRef = businessRef.collection('journalEntries').doc();
    const now = this.clock();
    let result;

    await db.runTransaction(async (transaction) => {
      const idemSnapshot = await transaction.get(idemRef);
      if (idemSnapshot.exists) {
        const prior = idemSnapshot.data();
        if (prior.createdBy !== uid) fail('Cette clé d’idempotence appartient à un autre membre.', 'IDEMPOTENCY_KEY_OWNED', 409);
        if (prior.fingerprint !== fingerprint) fail('Cette clé d’idempotence a déjà été utilisée pour une autre écriture.', 'IDEMPOTENCY_KEY_REUSED', 409);
        result = { ...prior.response, replayed: true };
        return;
      }

      const sourceSnapshot = await transaction.get(sourceRef);
      const targetSnapshot = targetRef ? await transaction.get(targetRef) : null;
      if (!sourceSnapshot.exists || sourceSnapshot.data().status !== 'active') fail('Caisse source introuvable ou archivée.', 'CASHBOX_NOT_ACTIVE', 404);
      if (targetRef && (!targetSnapshot.exists || targetSnapshot.data().status !== 'active')) fail('Caisse destinataire introuvable ou archivée.', 'TARGET_CASHBOX_NOT_ACTIVE', 404);
      if (targetRef && sourceRef.path === targetRef.path) fail('Un transfert entre deux caisses différentes est requis.', 'INVALID_TRANSFER_TARGET');

      const source = sourceSnapshot.data();
      const target = targetSnapshot?.data();
      const decreasesSource = payload.entryType === 'expense' || payload.entryType === 'transfer';
      if (decreasesSource && source.currentBalance < payload.amount) fail('Solde insuffisant dans la caisse source.', 'INSUFFICIENT_CASHBOX_BALANCE', 409);
      const sourceCounter = payload.entryType === 'income'
        ? ['currentBalance', 'totalIncome']
        : payload.entryType === 'expense'
          ? ['totalExpense']
          : ['transfersOut'];
      if (sourceCounter.some((field) => !Number.isSafeInteger(source[field] + payload.amount))) {
        fail('Le cumul de la caisse dépasserait la limite autorisée.', 'CASHBOX_BALANCE_OVERFLOW', 409);
      }

      const sourcePatch = {
        currentBalance: source.currentBalance + (payload.entryType === 'income' ? payload.amount : -payload.amount),
        totalIncome: source.totalIncome + (payload.entryType === 'income' ? payload.amount : 0),
        totalExpense: source.totalExpense + (payload.entryType === 'expense' ? payload.amount : 0),
        transfersOut: source.transfersOut + (payload.entryType === 'transfer' ? payload.amount : 0),
        updatedAt: now,
      };
      if (targetRef && ['currentBalance', 'transfersIn'].some((field) => !Number.isSafeInteger(target[field] + payload.amount))) {
        fail('Le solde de la caisse destinataire dépasserait la limite autorisée.', 'CASHBOX_BALANCE_OVERFLOW', 409);
      }

      const entry = {
        businessId,
        entryType: payload.entryType,
        cashboxId: payload.cashboxId,
        ...(targetRef ? { targetCashboxId: payload.targetCashboxId } : {}),
        amount: payload.amount,
        currency: 'XOF',
        category: payload.category,
        description: payload.description,
        date: payload.date,
        createdBy: uid,
        idempotencyKeyHash: keyHash,
        createdAt: now,
      };
      const response = serializeEntry(entry, entryRef.id);
      transaction.create(entryRef, entry);
      transaction.create(idemRef, { createdBy: uid, fingerprint, entryId: entryRef.id, response, createdAt: now });
      transaction.update(sourceRef, sourcePatch);
      if (targetRef) {
        transaction.update(targetRef, {
          currentBalance: target.currentBalance + payload.amount,
          transfersIn: target.transfersIn + payload.amount,
          updatedAt: now,
        });
      }
      result = { ...response, replayed: false };
    });
    return result;
  }

  async listJournalEntries(uid, businessId, filters = {}) {
    await this.authorize(uid, businessId, 'read');
    const { start, end } = parseDateRange(filters.startDate, filters.endDate);
    const page = Math.max(1, Number.parseInt(filters.page, 10) || 1);
    const limit = Math.min(100, Math.max(1, Number.parseInt(filters.limit, 10) || 50));
    const entries = await this._entriesInRange(businessId, start, end);
    const filtered = entries.filter((entry) => {
      if (filters.entryType && entry.entryType !== filters.entryType) return false;
      if (filters.category && entry.category !== filters.category) return false;
      if (filters.cashboxId && entry.cashboxId !== filters.cashboxId && entry.targetCashboxId !== filters.cashboxId) return false;
      return true;
    });
    const offset = (page - 1) * limit;
    return {
      entries: filtered.slice(offset, offset + limit),
      pagination: { page, limit, total: filtered.length, totalPages: Math.ceil(filtered.length / limit) },
      totals: this._sumEntries(filtered),
    };
  }

  async getCashComparison(uid, businessId, kind, currentPeriod, previousPeriod) {
    await this.authorize(uid, businessId, 'read');
    if (!['monthly', 'annual'].includes(kind)) fail('Type de période invalide.', 'INVALID_REPORT_PERIOD');
    try {
      periodBounds(kind, currentPeriod);
      periodBounds(kind, previousPeriod);
    } catch {
      fail('Période de comparaison invalide.', 'INVALID_REPORT_PERIOD');
    }
    const db = this.dbProvider();
    const businessRef = db.collection('businesses').doc(businessId);
    const readAll = async (transaction, collection) => {
      const documents = [];
      let query = collection.orderBy('createdAt', 'asc').limit(REPORT_READ_PAGE_SIZE);
      while (true) {
        const snapshot = await transaction.get(query);
        documents.push(...snapshot.docs);
        if (documents.length > REPORT_READ_MAX_DOCUMENTS) {
          fail('La source de trésorerie dépasse la limite de lecture complète.', 'CASHFLOW_SOURCE_TOO_LARGE', 422);
        }
        if (snapshot.docs.length < REPORT_READ_PAGE_SIZE) break;
        query = collection.orderBy('createdAt', 'asc').startAfter(snapshot.docs.at(-1)).limit(REPORT_READ_PAGE_SIZE);
      }
      return documents;
    };
    const [cashboxDocs, entryDocs] = await db.runTransaction(async (transaction) => {
      const cashboxRows = await readAll(transaction, businessRef.collection('cashboxes'));
      const journalRows = await readAll(transaction, businessRef.collection('journalEntries'));
      return [cashboxRows, journalRows];
    });
    const boxes = cashboxDocs.map((doc) => ({ id: doc.id, ...doc.data() }));
    const entries = entryDocs.map((doc) => ({ id: doc.id, ...doc.data() }));
    const today = this.clock();
    const coverageEndDate = new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), today.getUTCDate() + 1));
    let invalidCashboxDate = false;
    const latestBoxDate = boxes.reduce((latest, box) => {
      const createdAt = box.createdAt && typeof box.createdAt.toDate === 'function'
        ? box.createdAt.toDate()
        : box.createdAt instanceof Date ? box.createdAt : null;
      if (!createdAt || Number.isNaN(createdAt.getTime())) {
        invalidCashboxDate = true;
        return latest;
      }
      return createdAt > latest ? createdAt : latest;
    }, new Date(0));
    if (invalidCashboxDate) fail('La couverture du journal ne peut pas être établie.', 'CASHFLOW_COVERAGE_UNAVAILABLE', 422);
    const coverageStartDate = new Date(Date.UTC(
      latestBoxDate.getUTCFullYear(), latestBoxDate.getUTCMonth(), latestBoxDate.getUTCDate() + 1,
    ));
    const day = (date) => date.toISOString().slice(0, 10);
    const openingByCashbox = new Map(boxes.map((box) => {
      if (!Number.isSafeInteger(box.openingBalance) || box.openingBalance < 0 || box.currency !== 'XOF') {
        fail('Solde initial de caisse invalide.', 'INVALID_CASHBOX_DATA', 422);
      }
      return [box.id, box.openingBalance];
    }));
    const normalizedEntries = entries.map((entry) => {
      const dateValue = entry.date && typeof entry.date.toDate === 'function' ? entry.date.toDate() : new Date(entry.date);
      if (Number.isNaN(dateValue.getTime()) || !Number.isSafeInteger(entry.amount) || entry.amount <= 0 ||
          entry.currency !== 'XOF' || !['income', 'expense', 'transfer'].includes(entry.entryType)) {
        fail('Écriture de journal persistée invalide.', 'INVALID_JOURNAL_DATA', 422);
      }
      if (!openingByCashbox.has(entry.cashboxId)) fail('Caisse source absente du journal.', 'INVALID_JOURNAL_DATA', 422);
      if (entry.entryType === 'transfer' &&
          (!openingByCashbox.has(entry.targetCashboxId) || entry.targetCashboxId === entry.cashboxId)) {
        fail('Caisse destinataire invalide dans le journal.', 'INVALID_JOURNAL_DATA', 422);
      }
      const date = day(dateValue);
      if (date < day(coverageStartDate)) {
        const direction = entry.entryType === 'income' ? 1 : -1;
        if (entry.cashboxId && openingByCashbox.has(entry.cashboxId) && entry.entryType !== 'transfer') {
          openingByCashbox.set(entry.cashboxId, openingByCashbox.get(entry.cashboxId) + direction * entry.amount);
        } else if (entry.entryType === 'transfer') {
          if (openingByCashbox.has(entry.cashboxId)) openingByCashbox.set(entry.cashboxId, openingByCashbox.get(entry.cashboxId) - entry.amount);
          if (openingByCashbox.has(entry.targetCashboxId)) openingByCashbox.set(entry.targetCashboxId, openingByCashbox.get(entry.targetCashboxId) + entry.amount);
        }
        if (![entry.cashboxId, entry.targetCashboxId].filter(Boolean).every((id) =>
          !openingByCashbox.has(id) || (Number.isSafeInteger(openingByCashbox.get(id)) && openingByCashbox.get(id) >= 0))) {
          fail('Solde reconstruit hors limites.', 'INVALID_JOURNAL_DATA', 422);
        }
      }
      return {
        id: entry.id,
        cashboxId: entry.cashboxId,
        targetCashboxId: entry.targetCashboxId,
        type: entry.entryType,
        amount: entry.amount,
        date,
      };
    });
    const dataset = {
      currency: 'XOF',
      coverage: {
        start: day(coverageStartDate),
        end: day(coverageEndDate),
        complete: boxes.length > 0 && coverageStartDate < coverageEndDate,
      },
      boxes: boxes.map((box) => ({ id: box.id, opening: openingByCashbox.get(box.id) })),
      entries: normalizedEntries.filter((entry) => entry.date >= day(coverageStartDate) && entry.date < day(coverageEndDate)),
    };
    const { periodBounds: getBounds } = require('../prototypes/wo07');
    const currentBounds = getBounds(kind, currentPeriod);
    if (currentBounds.end === day(coverageEndDate)) {
      dataset.closingByDate = {
        [currentBounds.end]: Object.fromEntries(boxes
          .filter((box) => Number.isSafeInteger(box.currentBalance) && box.currentBalance >= 0 && box.currency === 'XOF')
          .map((box) => [box.id, box.currentBalance])),
      };
    }
    try {
      return cashComparison(dataset, kind, currentPeriod, previousPeriod);
    } catch (error) {
      if (error instanceof AppError) throw error;
      fail('Les données persistées ne permettent pas de calculer le rapport.', 'INVALID_JOURNAL_DATA', 422);
    }
  }

  async getCashboxSummary(uid, businessId, cashboxId, filters = {}) {
    await this.authorize(uid, businessId, 'read');
    const { start, end } = parseDateRange(filters.startDate, filters.endDate);
    const db = this.dbProvider();
    const cashboxRef = db.collection('businesses').doc(businessId).collection('cashboxes').doc(cashboxId);
    const cashboxSnapshot = await cashboxRef.get();
    if (!cashboxSnapshot.exists) fail('Caisse introuvable.', 'CASHBOX_NOT_FOUND', 404);
    const cashbox = cashboxSnapshot.data();
    const allPeriodEntries = await this._entriesInRange(businessId, start, end);
    const periodEntries = allPeriodEntries.filter((entry) => entry.cashboxId === cashboxId || entry.targetCashboxId === cashboxId);
    const totals = this._sumEntries(periodEntries, cashboxId);
    const expectedBalance = cashbox.openingBalance + cashbox.totalIncome - cashbox.totalExpense + cashbox.transfersIn - cashbox.transfersOut;
    return {
      cashbox: serializeCashbox(cashbox, cashboxId),
      period: { startDate: start.toISOString(), endDate: end.toISOString(), ...totals },
      reconciliation: {
        expectedCurrentBalance: expectedBalance,
        recordedCurrentBalance: cashbox.currentBalance,
        difference: cashbox.currentBalance - expectedBalance,
        balanced: cashbox.currentBalance === expectedBalance,
      },
    };
  }

  async _entriesInRange(businessId, start, end) {
    const snapshot = await this.dbProvider().collection('businesses').doc(businessId)
      .collection('journalEntries')
      .where('date', '>=', start)
      .where('date', '<=', end)
      .orderBy('date', 'desc')
      .limit(MAX_RANGE_ENTRIES + 1)
      .get();
    if (snapshot.size > MAX_RANGE_ENTRIES) fail('Cette période contient trop d’écritures ; réduisez la plage de dates.', 'JOURNAL_RANGE_TOO_LARGE', 422);
    return snapshot.docs.map((doc) => serializeEntry(doc.data(), doc.id));
  }

  _sumEntries(entries, cashboxId = null) {
    const totals = { grossIncome: 0, grossExpense: 0, transfersIn: 0, transfersOut: 0, transferCount: 0, entryCount: entries.length };
    const add = (field, value) => {
      if (!Number.isSafeInteger(totals[field] + value)) {
        fail('Le total dépasse la précision entière autorisée.', 'JOURNAL_TOTAL_OVERFLOW', 422);
      }
      totals[field] += value;
    };
    for (const entry of entries) {
      if (entry.entryType === 'income') add('grossIncome', entry.amount);
      else if (entry.entryType === 'expense') add('grossExpense', entry.amount);
      else if (entry.entryType === 'transfer') {
        add('transferCount', 1);
        if (cashboxId) {
          if (entry.targetCashboxId === cashboxId) add('transfersIn', entry.amount);
          if (entry.cashboxId === cashboxId) add('transfersOut', entry.amount);
        }
      }
    }
    return totals;
  }
}

module.exports = new BusinessLedgerService();
module.exports.BusinessLedgerService = BusinessLedgerService;
module.exports.validateCashboxInput = validateCashboxInput;
module.exports.validateCashboxUpdate = validateCashboxUpdate;
module.exports.validateJournalInput = validateJournalInput;
module.exports.validateIdempotencyKey = validateIdempotencyKey;
module.exports.parseDateRange = parseDateRange;
