const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');

const ALLOWED_TYPES = new Set([
  'transactionAlert',
  'budgetWarning',
  'recurringReminder',
  'ruleExecution',
  'systemNotification',
  'promotionAlert',
]);

const ALLOWED_CHANNELS = new Set(['push', 'inApp', 'email', 'sms']);
const SERVER_FIELDS = new Set([
  'id',
  'userId',
  'severity',
  'isRead',
  'createdAt',
  'expiresAt',
]);

const TYPE_SEVERITY = Object.freeze({
  transactionAlert: 'info',
  budgetWarning: 'warning',
  recurringReminder: 'info',
  ruleExecution: 'info',
  systemNotification: 'info',
  promotionAlert: 'info',
});

const TYPE_TTL_DAYS = Object.freeze({
  transactionAlert: 30,
  budgetWarning: 30,
  recurringReminder: 1,
  ruleExecution: 7,
  systemNotification: 7,
  promotionAlert: 30,
});

const CLIENT_FIELDS = new Set([
  'type',
  'title',
  'message',
  'description',
  'dataJson',
  'channels',
]);

function invalid(message, code = 'INVALID_NOTIFICATION') {
  return new AppError(message, 400, code);
}

function assertSafeData(value, path = 'dataJson') {
  if (
    value === null ||
    typeof value === 'string' ||
    typeof value === 'number' ||
    typeof value === 'boolean'
  ) {
    return;
  }
  if (typeof value !== 'object') {
    throw invalid(`${path} doit être un objet JSON.`);
  }

  if (Array.isArray(value)) {
    value.forEach((item, index) => assertSafeData(item, `${path}[${index}]`));
    return;
  }

  for (const [key, item] of Object.entries(value)) {
    if (SERVER_FIELDS.has(key)) {
      throw invalid(`Le champ système ${path}.${key} est réservé au serveur.`, 'FORBIDDEN_NOTIFICATION_FIELD');
    }
    if (item !== null && typeof item === 'object') {
      assertSafeData(item, `${path}.${key}`);
    }
  }
}

function normalizeNotificationInput(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw invalid('Le payload de notification doit être un objet.');
  }

  const forbidden = Object.keys(input).filter((key) => SERVER_FIELDS.has(key));
  if (forbidden.length > 0) {
    throw invalid(
      `Les champs réservés au serveur sont interdits: ${forbidden.join(', ')}.`,
      'FORBIDDEN_NOTIFICATION_FIELD',
    );
  }

  const unknown = Object.keys(input).filter((key) => !CLIENT_FIELDS.has(key));
  if (unknown.length > 0) {
    throw invalid(`Champ de notification non autorisé: ${unknown.join(', ')}.`);
  }

  const { type, title, message, description, dataJson, channels } = input;
  if (typeof type !== 'string' || !ALLOWED_TYPES.has(type)) {
    throw invalid('Le type de notification est invalide.');
  }
  if (typeof title !== 'string' || title.trim().length === 0 || title.length > 200) {
    throw invalid('Le titre de notification est invalide.');
  }
  if (typeof message !== 'string' || message.trim().length === 0 || message.length > 2000) {
    throw invalid('Le message de notification est invalide.');
  }
  if (description !== undefined && description !== null &&
      (typeof description !== 'string' || description.length > 4000)) {
    throw invalid('La description de notification est invalide.');
  }
  if (dataJson !== undefined) {
    assertSafeData(dataJson);
  }
  if (!Array.isArray(channels) || channels.length === 0 ||
      channels.some((channel) => typeof channel !== 'string' || !ALLOWED_CHANNELS.has(channel))) {
    throw invalid('Les canaux de notification sont invalides.');
  }

  return {
    type,
    title: title.trim(),
    message: message.trim(),
    ...(description == null ? {} : { description }),
    ...(dataJson === undefined ? {} : { dataJson }),
    channels: [...new Set(channels)],
  };
}

function buildNotificationDocument(uid, input, now = new Date()) {
  if (!uid || typeof uid !== 'string') {
    throw new AppError('Utilisateur authentifié requis', 401, 'AUTH_REQUIRED');
  }
  const normalized = normalizeNotificationInput(input);
  const expiresAt = new Date(now.getTime() + TYPE_TTL_DAYS[normalized.type] * 24 * 60 * 60 * 1000);

  return {
    ...normalized,
    userId: uid,
    severity: TYPE_SEVERITY[normalized.type],
    isRead: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    expiresAt,
  };
}

async function createNotification(uid, input) {
  const db = getDb();
  const ref = db.collection('users').doc(uid).collection('notifications').doc();
  const document = buildNotificationDocument(uid, input);
  await ref.set(document);
  return { notificationId: ref.id };
}

module.exports = {
  ALLOWED_TYPES,
  ALLOWED_CHANNELS,
  TYPE_SEVERITY,
  TYPE_TTL_DAYS,
  normalizeNotificationInput,
  buildNotificationDocument,
  createNotification,
};
