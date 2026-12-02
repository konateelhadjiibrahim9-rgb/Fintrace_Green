/**
 * Masque les données sensibles avant journalisation.
 *
 * Les logs d'erreur contenaient le corps complet des requêtes : mots de passe,
 * codes OTP, jetons, images en base64. Les logs sont souvent plus largement
 * accessibles que la base de données.
 */

const SENSITIVE_KEY = /pass(word)?|pwd|otp|code|token|secret|authorization|cookie|api[-_]?key|private|pin|cvv|card|image|photo|picture|base64|signature/i;
const MAX_DEPTH = 4;
const MAX_STRING = 300;

function redact(value, depth = 0) {
  if (value === null || value === undefined) return value;

  if (typeof value === 'string') {
    return value.length > MAX_STRING ? `${value.slice(0, 40)}…[tronqué, ${value.length} caractères]` : value;
  }
  if (typeof value !== 'object') return value;
  if (depth >= MAX_DEPTH) return '[profondeur max]';

  if (Array.isArray(value)) return value.slice(0, 20).map((item) => redact(item, depth + 1));

  const out = {};
  for (const [key, val] of Object.entries(value)) {
    out[key] = SENSITIVE_KEY.test(key) ? '[MASQUÉ]' : redact(val, depth + 1);
  }
  return out;
}

module.exports = { redact };
