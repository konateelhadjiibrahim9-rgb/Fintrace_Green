const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const {
  PAYMENT_METHODS,
  CANONICAL_PAYMENT_TRANSACTION_COLLECTION,
  getPublicPaymentMethods,
} = require('../config/paymentConfig');

const PAYMENT_METHOD_TYPES = new Set([
  'mobileMoney',
  'bankCard',
  'bankTransfer',
  'cash',
]);

const PAYMENT_METHOD_INPUT_FIELDS = new Set([
  'type',
  'name',
  'isDefault',
  'mobileMoneyProvider',
  'phoneNumber',
  'cardLastFourDigits',
  'cardBrand',
  'cardHolderName',
  'bankName',
  'accountNumber',
  'accountHolderName',
]);

function asOptionalText(value, field, maxLength = 120) {
  if (value === undefined || value === null || value === '') return undefined;
  const text = String(value).trim();
  if (!text || text.length > maxLength) {
    throw new AppError(`Champ ${field} invalide`, 400, 'PAYMENT_METHOD_INVALID_FIELD');
  }
  return text;
}

function maskIdentifier(value, field) {
  if (value === undefined || value === null || value === '') return undefined;
  const digits = String(value).replace(/\D/g, '');
  if (digits.length < 4) {
    throw new AppError(`Champ ${field} invalide`, 400, 'PAYMENT_METHOD_INVALID_FIELD');
  }
  return `••••${digits.slice(-4)}`;
}

function normalizePaymentMethodInput(input = {}) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new AppError('Moyen de paiement invalide', 400, 'PAYMENT_METHOD_INVALID');
  }

  for (const key of Object.keys(input)) {
    if (!PAYMENT_METHOD_INPUT_FIELDS.has(key)) {
      throw new AppError(
        `Champ ${key} non autorisé pour un moyen de paiement`,
        400,
        'PAYMENT_METHOD_FIELD_FORBIDDEN',
      );
    }
  }

  const type = String(input.type || '');
  if (!PAYMENT_METHOD_TYPES.has(type)) {
    throw new AppError('Type de moyen de paiement invalide', 400, 'PAYMENT_METHOD_INVALID_TYPE');
  }

  const name = asOptionalText(input.name, 'name', 80);
  if (!name) {
    throw new AppError('Le nom du moyen de paiement est requis', 400, 'PAYMENT_METHOD_NAME_REQUIRED');
  }

  const result = {
    type,
    name,
  };

  if (input.isDefault !== undefined) {
    if (typeof input.isDefault !== 'boolean') {
      throw new AppError('isDefault doit être booléen', 400, 'PAYMENT_METHOD_INVALID_FIELD');
    }
    result.isDefault = input.isDefault;
  }

  const mobileMoneyProvider = asOptionalText(input.mobileMoneyProvider, 'mobileMoneyProvider', 40);
  const cardBrand = asOptionalText(input.cardBrand, 'cardBrand', 40);
  const cardHolderName = asOptionalText(input.cardHolderName, 'cardHolderName', 120);
  const bankName = asOptionalText(input.bankName, 'bankName', 120);
  const accountHolderName = asOptionalText(input.accountHolderName, 'accountHolderName', 120);

  if (mobileMoneyProvider) result.mobileMoneyProvider = mobileMoneyProvider;
  if (cardBrand) result.cardBrand = cardBrand;
  if (cardHolderName) result.cardHolderName = cardHolderName;
  if (bankName) result.bankName = bankName;
  if (accountHolderName) result.accountHolderName = accountHolderName;

  const phoneNumber = maskIdentifier(input.phoneNumber, 'phoneNumber');
  const accountNumber = maskIdentifier(input.accountNumber, 'accountNumber');
  if (phoneNumber) result.phoneNumber = phoneNumber;
  if (accountNumber) result.accountNumber = accountNumber;

  if (input.cardLastFourDigits !== undefined) {
    const lastFour = String(input.cardLastFourDigits).replace(/\D/g, '');
    if (lastFour.length !== 4) {
      throw new AppError('cardLastFourDigits doit contenir quatre chiffres', 400, 'PAYMENT_METHOD_INVALID_FIELD');
    }
    result.cardLastFourDigits = lastFour;
  }

  return result;
}

function serializePaymentMethod(doc) {
  const data = doc.data();
  const serializeDate = (value) => {
    if (!value) return null;
    if (value.toDate && typeof value.toDate === 'function') return value.toDate().toISOString();
    if (value instanceof Date) return value.toISOString();
    return value;
  };
  return {
    id: doc.id,
    ...data,
    createdAt: serializeDate(data.createdAt),
    updatedAt: serializeDate(data.updatedAt),
  };
}

class PaymentService {
  getMethods() {
    return getPublicPaymentMethods();
  }

  createPaymentIntent({ userId, methodId }) {
    if (!userId) {
      throw new AppError('Utilisateur authentifié requis', 401, 'AUTH_REQUIRED');
    }
    const method = PAYMENT_METHODS[methodId];
    if (!method) {
      throw new AppError('Moyen de paiement inconnu', 400, 'PAYMENT_METHOD_UNKNOWN');
    }

    // There is intentionally no Firestore write here. An intent can only be
    // persisted once a real server connector and signed callback are enabled.
    if (!method.enabled) {
      throw new AppError(
        `Le moyen de paiement ${method.label} n'est pas disponible.`,
        409,
        'PAYMENT_METHOD_UNAVAILABLE',
      );
    }

    throw new AppError('Aucun connecteur de paiement actif', 503, 'PAYMENT_CONNECTOR_UNAVAILABLE');
  }

  async getUserPaymentMethods(userId) {
    const snapshot = await getDb()
      .collection('paymentMethods')
      .where('userId', '==', userId)
      .orderBy('createdAt', 'desc')
      .get();
    return snapshot.docs.map(serializePaymentMethod);
  }

  async createUserPaymentMethod(userId, input) {
    const safe = normalizePaymentMethodInput(input);
    const db = getDb();
    const ref = db.collection('paymentMethods').doc();
    const now = admin.firestore.Timestamp.now();

    await db.runTransaction(async (transaction) => {
      if (safe.isDefault === true) {
        const defaults = await transaction.get(
          db.collection('paymentMethods')
            .where('userId', '==', userId)
            .where('isDefault', '==', true),
        );
        defaults.docs.forEach((doc) => transaction.update(doc.ref, {
          isDefault: false,
          updatedAt: now,
        }));
      }

      transaction.set(ref, {
        ...safe,
        userId,
        isDefault: safe.isDefault === true,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      });
    });

    return serializePaymentMethod(await ref.get());
  }

  async updateUserPaymentMethod(userId, methodId, input) {
    const safe = normalizePaymentMethodInput(input);
    const db = getDb();
    const ref = db.collection('paymentMethods').doc(methodId);
    const now = admin.firestore.Timestamp.now();
    let updated;

    await db.runTransaction(async (transaction) => {
      const currentSnapshot = await transaction.get(ref);
      if (!currentSnapshot.exists || currentSnapshot.data().userId !== userId) {
        throw new AppError('Moyen de paiement introuvable', 404, 'PAYMENT_METHOD_NOT_FOUND');
      }
      const current = currentSnapshot.data();
      const nextIsDefault = safe.isDefault ?? current.isDefault === true;

      if (nextIsDefault) {
        const defaults = await transaction.get(
          db.collection('paymentMethods')
            .where('userId', '==', userId)
            .where('isDefault', '==', true),
        );
        defaults.docs
          .filter((doc) => doc.id !== methodId)
          .forEach((doc) => transaction.update(doc.ref, {
            isDefault: false,
            updatedAt: now,
          }));
      }

      transaction.update(ref, {
        ...safe,
        isDefault: nextIsDefault,
        updatedAt: now,
      });
      updated = { ...current, ...safe, isDefault: nextIsDefault, updatedAt: now };
    });

    return serializePaymentMethod({ id: methodId, data: () => updated });
  }

  async deactivateUserPaymentMethod(userId, methodId) {
    const db = getDb();
    const ref = db.collection('paymentMethods').doc(methodId);
    const now = admin.firestore.Timestamp.now();
    await db.runTransaction(async (transaction) => {
      const snapshot = await transaction.get(ref);
      if (!snapshot.exists || snapshot.data().userId !== userId) {
        throw new AppError('Moyen de paiement introuvable', 404, 'PAYMENT_METHOD_NOT_FOUND');
      }
      transaction.update(ref, { isActive: false, isDefault: false, updatedAt: now });
    });
    return { id: methodId, isActive: false, isDefault: false };
  }

  async setDefaultUserPaymentMethod(userId, methodId) {
    const db = getDb();
    const ref = db.collection('paymentMethods').doc(methodId);
    const now = admin.firestore.Timestamp.now();
    await db.runTransaction(async (transaction) => {
      const target = await transaction.get(ref);
      if (!target.exists || target.data().userId !== userId || target.data().isActive === false) {
        throw new AppError('Moyen de paiement introuvable', 404, 'PAYMENT_METHOD_NOT_FOUND');
      }
      const defaults = await transaction.get(
        db.collection('paymentMethods')
          .where('userId', '==', userId)
          .where('isDefault', '==', true),
      );
      defaults.docs
        .filter((doc) => doc.id !== methodId)
        .forEach((doc) => transaction.update(doc.ref, { isDefault: false, updatedAt: now }));
      transaction.update(ref, { isDefault: true, updatedAt: now });
    });
    return { id: methodId, isActive: true, isDefault: true };
  }

  async getUserTransactions(userId) {
    const snapshot = await getDb()
      .collection(CANONICAL_PAYMENT_TRANSACTION_COLLECTION)
      .where('userId', '==', userId)
      .orderBy('createdAt', 'desc')
      .limit(50)
      .get();

    return snapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  }
}

module.exports = new PaymentService();
module.exports.normalizePaymentMethodInput = normalizePaymentMethodInput;
