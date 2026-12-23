const crypto = require('crypto');

/**
 * Primitives de sécurité partagées par tous les flux OTP
 * (vérification de compte, vérification mobile money).
 */

const OTP_LENGTH = 6;

/** Code à 6 chiffres issu d'un générateur cryptographique (jamais Math.random). */
function generateCode() {
  return String(crypto.randomInt(0, 10 ** OTP_LENGTH)).padStart(OTP_LENGTH, '0');
}

function getSecret() {
  const secret = process.env.OTP_HMAC_SECRET;
  if (!secret || secret.length < 16) {
    const error = new Error(
      'OTP_HMAC_SECRET manquant ou trop court (16 caractères minimum) : impossible de protéger les codes OTP.',
    );
    error.code = 'OTP_SECRET_MISSING';
    throw error;
  }
  return secret;
}

/** Échoue tôt si la configuration est incomplète (avant de consommer un quota ou d'écrire). */
function assertConfigured() {
  getSecret();
}

/**
 * Empreinte d'un code, liée à sa session. Un HMAC avec un secret serveur est
 * indispensable : un simple hash d'un code à 6 chiffres se retrouve en
 * quelques millisecondes si la base fuit.
 */
function hashCode(sessionId, code) {
  return crypto.createHmac('sha256', getSecret()).update(`${sessionId}:${code}`).digest('hex');
}

function safeEqual(a, b) {
  const left = Buffer.from(String(a));
  const right = Buffer.from(String(b));
  return left.length === right.length && crypto.timingSafeEqual(left, right);
}

/**
 * Compare le code saisi à la session stockée, en temps constant.
 * Les sessions créées avant ce correctif portent encore `otp` en clair (elles
 * expirent en 10 minutes) : on les accepte le temps de la transition.
 */
function codeMatches(sessionId, session, candidate) {
  const code = String(candidate == null ? '' : candidate).trim();
  if (session.otpHash) return safeEqual(hashCode(sessionId, code), session.otpHash);
  if (typeof session.otp === 'string') return safeEqual(session.otp, code);
  return false;
}

/** Empreinte stable d'un contact (e-mail / téléphone) pour les compteurs, sans le stocker en clair. */
function contactKey(contact) {
  return crypto
    .createHash('sha256')
    .update(String(contact).trim().toLowerCase())
    .digest('hex')
    .slice(0, 32);
}

/**
 * Décompte une demande de code pour une clé (utilisateur ou destinataire).
 * Compteur en transaction Firestore : fiable avec plusieurs instances,
 * contrairement à un limiteur en mémoire.
 * @returns {Promise<boolean>} false si la limite est atteinte
 */
async function consumeRateLimit(db, key, { max = 5, windowMs = 15 * 60 * 1000 } = {}) {
  const ref = db.collection('otpRateLimits').doc(key);
  const nowMs = Date.now();

  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.exists ? snap.data() : null;

    if (!data || nowMs - data.windowStart >= windowMs) {
      tx.set(ref, { count: 1, windowStart: nowMs });
      return true;
    }
    if (data.count >= max) return false;

    tx.update(ref, { count: data.count + 1 });
    return true;
  });
}

/**
 * Le code peut-il apparaître dans une réponse API ou un log ?
 * Seulement si on l'a demandé explicitement ET qu'on est en développement :
 * NODE_ENV seul ne suffit pas (une mauvaise valeur en production l'exposerait).
 */
function canExposeOtp() {
  return process.env.NODE_ENV === 'development' && process.env.EXPOSE_DEV_OTP === 'true';
}

module.exports = {
  OTP_LENGTH,
  generateCode,
  assertConfigured,
  hashCode,
  codeMatches,
  contactKey,
  consumeRateLimit,
  canExposeOtp,
};
