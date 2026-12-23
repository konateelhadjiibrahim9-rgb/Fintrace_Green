const crypto = require('crypto');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const businessService = require('./business.service');
const { businessAging } = require('../domain/businessAging');

const COLLECTION_BY_KIND = Object.freeze({ payable: 'payables', receivable: 'receivables' });
const MAX_AMOUNT = Number.MAX_SAFE_INTEGER;

function fail(message, code, statusCode = 400) {
  throw new AppError(message, statusCode, code);
}

function kindValue(kind) {
  if (!Object.hasOwn(COLLECTION_BY_KIND, kind)) fail('Nature de document invalide.', 'INVALID_OBLIGATION_KIND');
  return kind;
}

function documentIdValue(value) {
  if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(value)) {
    fail('Identifiant de document invalide.', 'INVALID_OBLIGATION_ID');
  }
  return value;
}

function amount(value, { positive = false, field = 'montant' } = {}) {
  const parsed = typeof value === 'number'
    ? value
    : typeof value === 'string' && /^\d+$/.test(value.trim()) ? Number(value.trim()) : Number.NaN;
  if (!Number.isSafeInteger(parsed) || parsed < (positive ? 1 : 0) || parsed > MAX_AMOUNT) {
    fail(`${field} doit être un montant entier en XOF.`, 'INVALID_XOF_AMOUNT');
  }
  return parsed;
}

function dateValue(value, { optional = false } = {}) {
  if (optional && (value === null || value === undefined || value === '')) return null;
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    fail('La date doit respecter le format YYYY-MM-DD.', 'INVALID_OBLIGATION_DATE');
  }
  const parsed = new Date(`${value}T00:00:00.000Z`);
  if (!Number.isFinite(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
    fail('Date invalide.', 'INVALID_OBLIGATION_DATE');
  }
  return value;
}

function validateCreate(input = {}) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) fail('Document invalide.', 'INVALID_OBLIGATION');
  const counterpartyName = typeof input.counterpartyName === 'string' ? input.counterpartyName.trim() : '';
  if (counterpartyName.length < 2 || counterpartyName.length > 160) {
    fail('Le nom du fournisseur ou du client doit contenir entre 2 et 160 caractères.', 'INVALID_COUNTERPARTY_NAME');
  }
  const reference = input.reference == null || input.reference === '' ? null : input.reference;
  if (reference !== null && (typeof reference !== 'string' || reference.trim().length > 120)) {
    fail('Référence de document invalide.', 'INVALID_OBLIGATION_REFERENCE');
  }
  return {
    counterpartyName,
    reference: reference === null ? null : reference.trim(),
    initialAmount: amount(input.initialAmount, { positive: true, field: 'Montant initial' }),
    dueDate: dateValue(input.dueDate, { optional: true }),
  };
}

function validateIdempotencyKey(key) {
  if (typeof key !== 'string' || !/^[A-Za-z0-9._:-]{8,128}$/.test(key)) {
    fail('Idempotency-Key requis, de 8 à 128 caractères autorisés.', 'IDEMPOTENCY_KEY_REQUIRED');
  }
  return key;
}

function serializeDocument(data, id, kind) {
  return {
    id,
    kind,
    counterpartyName: data.counterpartyName,
    reference: data.reference ?? null,
    initialAmount: data.initialAmount,
    openAmount: data.openAmount,
    dueDate: data.dueDate ?? null,
    currency: 'XOF',
    status: data.openAmount === 0 ? 'settled' : 'open',
    createdAt: data.createdAt instanceof Date ? data.createdAt.toISOString() : data.createdAt,
    updatedAt: data.updatedAt instanceof Date ? data.updatedAt.toISOString() : data.updatedAt,
  };
}

function serializeSettlement(data, id) {
  return {
    id,
    amount: data.amount,
    date: data.date,
    currency: 'XOF',
    createdAt: data.createdAt instanceof Date ? data.createdAt.toISOString() : data.createdAt,
  };
}

class BusinessObligationsService {
  constructor({ dbProvider = getDb, authorize = (uid, businessId, permission) => businessService.requirePermission(uid, businessId, permission), clock = () => new Date() } = {}) {
    this.dbProvider = dbProvider;
    this.authorize = authorize;
    this.clock = clock;
  }

  _collection(businessId, kind) {
    return this.dbProvider().collection('businesses').doc(businessId).collection(COLLECTION_BY_KIND[kind]);
  }

  async create(uid, businessId, kind, input, rawKey) {
    kindValue(kind);
    await this.authorize(uid, businessId, 'obligations:manage');
    const values = validateCreate(input);
    const key = validateIdempotencyKey(rawKey);
    const fingerprint = crypto.createHash('sha256').update(JSON.stringify({ kind, ...values })).digest('hex');
    const db = this.dbProvider();
    const businessRef = db.collection('businesses').doc(businessId);
    const now = this.clock();
    const ref = businessRef.collection(COLLECTION_BY_KIND[kind]).doc();
    const keyHash = crypto.createHash('sha256').update(`${kind}:${key}`).digest('hex');
    const idemRef = businessRef.collection('obligationCreateIdempotency').doc(keyHash);
    const record = {
      businessId,
      kind,
      ...values,
      openAmount: values.initialAmount,
      currency: 'XOF',
      createdBy: uid,
      createdAt: now,
      updatedAt: now,
    };
    let result;
    await db.runTransaction(async (transaction) => {
      const priorSnapshot = await transaction.get(idemRef);
      if (priorSnapshot.exists) {
        const prior = priorSnapshot.data();
        if (prior.createdBy !== uid) fail('Cette clé d’idempotence appartient à un autre membre.', 'IDEMPOTENCY_KEY_OWNED', 409);
        if (prior.fingerprint !== fingerprint) fail('Clé d’idempotence réutilisée avec un autre document.', 'IDEMPOTENCY_KEY_REUSED', 409);
        result = { ...prior.response, replayed: true };
        return;
      }
      const response = serializeDocument(record, ref.id, kind);
      transaction.create(ref, record);
      transaction.create(idemRef, { createdBy: uid, fingerprint, response, createdAt: now });
      result = { ...response, replayed: false };
    });
    return result;
  }

  async list(uid, businessId, kind, asOf) {
    kindValue(kind);
    await this.authorize(uid, businessId, 'read');
    const snapshot = await this._collection(businessId, kind).get();
    const documents = snapshot.docs.map((doc) => serializeDocument(doc.data(), doc.id, kind));
    const openDocuments = documents.filter((doc) => doc.openAmount > 0);
    const date = dateValue(asOf ?? this.clock().toISOString().slice(0, 10));
    const agingInput = openDocuments.map((doc) => ({
      id: `${kind}:${doc.id}`,
      kind,
      open: doc.openAmount,
      dueDate: doc.dueDate,
    }));
    return { asOf: date, currency: 'XOF', documents, aging: businessAging(agingInput, date)[kind] };
  }

  async get(uid, businessId, kind, documentId) {
    kindValue(kind);
    documentIdValue(documentId);
    await this.authorize(uid, businessId, 'read');
    const ref = this._collection(businessId, kind).doc(documentId);
    const snapshot = await ref.get();
    if (!snapshot.exists) fail('Document d’échéance introuvable.', 'OBLIGATION_NOT_FOUND', 404);
    const settlementsSnapshot = await ref.collection('settlements').orderBy('date', 'asc').get();
    return {
      document: serializeDocument(snapshot.data(), documentId, kind),
      settlements: settlementsSnapshot.docs.map((doc) => serializeSettlement(doc.data(), doc.id)),
    };
  }

  async settle(uid, businessId, kind, documentId, input, rawKey) {
    kindValue(kind);
    documentIdValue(documentId);
    await this.authorize(uid, businessId, 'obligations:manage');
    const settlement = {
      amount: amount(input?.amount, { positive: true }),
      date: dateValue(input?.date),
    };
    const key = validateIdempotencyKey(rawKey);
    const fingerprint = crypto.createHash('sha256').update(JSON.stringify(settlement)).digest('hex');
    const db = this.dbProvider();
    const businessRef = db.collection('businesses').doc(businessId);
    const documentRef = businessRef.collection(COLLECTION_BY_KIND[kind]).doc(documentId);
    const keyHash = crypto.createHash('sha256').update(`${kind}:${documentId}:${key}`).digest('hex');
    const idemRef = businessRef.collection('obligationSettlementIdempotency').doc(keyHash);
    const settlementRef = documentRef.collection('settlements').doc();
    const now = this.clock();
    let result;

    await db.runTransaction(async (transaction) => {
      const priorSnapshot = await transaction.get(idemRef);
      if (priorSnapshot.exists) {
        const prior = priorSnapshot.data();
        if (prior.createdBy !== uid) fail('Cette clé d’idempotence appartient à un autre membre.', 'IDEMPOTENCY_KEY_OWNED', 409);
        if (prior.fingerprint !== fingerprint) fail('Clé d’idempotence réutilisée avec un autre règlement.', 'IDEMPOTENCY_KEY_REUSED', 409);
        result = { ...prior.response, replayed: true };
        return;
      }
      const documentSnapshot = await transaction.get(documentRef);
      if (!documentSnapshot.exists) fail('Document d’échéance introuvable.', 'OBLIGATION_NOT_FOUND', 404);
      const data = documentSnapshot.data();
      if (!Number.isSafeInteger(data.openAmount) || data.openAmount < 0) {
        fail('Solde ouvert persistant invalide.', 'INVALID_OBLIGATION_BALANCE', 422);
      }
      if (settlement.amount > data.openAmount) fail('Le règlement dépasse le solde ouvert.', 'SETTLEMENT_EXCEEDS_BALANCE', 409);
      const remaining = data.openAmount - settlement.amount;
      const settlementData = { ...settlement, currency: 'XOF', createdBy: uid, createdAt: now };
      const response = {
        settlement: serializeSettlement(settlementData, settlementRef.id),
        document: serializeDocument({ ...data, openAmount: remaining, updatedAt: now }, documentId, kind),
      };
      transaction.create(settlementRef, settlementData);
      transaction.update(documentRef, { openAmount: remaining, updatedAt: now });
      transaction.create(idemRef, { createdBy: uid, fingerprint, response, createdAt: now });
      result = { ...response, replayed: false };
    });
    return result;
  }
}

module.exports = new BusinessObligationsService();
module.exports.BusinessObligationsService = BusinessObligationsService;
module.exports.validateCreate = validateCreate;
module.exports.validateIdempotencyKey = validateIdempotencyKey;
