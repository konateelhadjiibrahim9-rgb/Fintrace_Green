const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');
const dotenv = require('dotenv');
const logger = require('../utils/logger');

// Scripts executed directly (rather than through src/index.js) need the same
// credential source as the HTTP server. The file remains ignored by Git.
dotenv.config({ path: path.join(__dirname, '..', '..', '.env') });

let db;
let auth;
let storage;
let messaging;

const PRODUCTION_PROJECT_ID = 'fintrace-green-pro';

function configurationError(message) {
  return new Error(`Configuration Firebase invalide : ${message}`);
}

function createCredential(serviceAccount, source) {
  try {
    return admin.credential.cert(serviceAccount);
  } catch (_) {
    // Do not include credential values or parsing details in logs/errors.
    throw configurationError(`credentials ${source} invalides ou incomplets.`);
  }
}

function assertTestProjectIsolated(projectId, credentialProjectId = projectId) {
  if (!projectId || projectId === PRODUCTION_PROJECT_ID) {
    throw configurationError(
      'un environnement de test exige FIREBASE_PROJECT_ID dédié, différent de la production.',
    );
  }
  if (
    credentialProjectId === PRODUCTION_PROJECT_ID ||
    credentialProjectId !== projectId
  ) {
    throw configurationError(
      'les credentials locaux doivent correspondre au projet Firebase de test et non à la production.',
    );
  }
}

function getFirebaseCredentialConfiguration() {
  const isTestEnvironment =
    process.env.NODE_ENV === 'test' || process.env.FINTRACE_ENV === 'test';
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const useEmulators = isTestEnvironment
    && Boolean(process.env.FIRESTORE_EMULATOR_HOST)
    && Boolean(process.env.FIREBASE_AUTH_EMULATOR_HOST);

  // A backend test process must fail closed. It must never inherit the
  // historical production fallback or silently write to the live project.
  if (isTestEnvironment) assertTestProjectIsolated(projectId);

  if (isTestEnvironment && !useEmulators) {
    throw configurationError(
      'le backend de test doit utiliser Firebase Local Emulator Suite.',
    );
  }

  // The local Emulator Suite does not require a service-account credential.
  // Fail closed on the project id and use the Admin SDK's emulator routing
  // instead of ever loading a production key during isolated tests.
  if (useEmulators) {
    return {
      credential: null,
      projectId,
      source: 'Firebase Emulator Suite',
    };
  }

  const effectiveProjectId = projectId || PRODUCTION_PROJECT_ID;
  const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');

  if (fs.existsSync(keyFilePath)) {
    let serviceAccount;
    try {
      serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
    } catch (_) {
      throw configurationError('serviceAccountKey.json est illisible.');
    }

    if (!serviceAccount.project_id || !serviceAccount.client_email || !serviceAccount.private_key) {
      throw configurationError('serviceAccountKey.json doit contenir project_id, client_email et private_key.');
    }

    if (isTestEnvironment) {
      assertTestProjectIsolated(effectiveProjectId, serviceAccount.project_id);
    }

    return {
      credential: createCredential(serviceAccount, 'serviceAccountKey.json'),
      projectId: serviceAccount.project_id,
      source: 'serviceAccountKey.json',
    };
  }

  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const privateKey = process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n');
  if (!clientEmail || !privateKey) {
    throw configurationError('définissez FIREBASE_CLIENT_EMAIL et FIREBASE_PRIVATE_KEY, ou utilisez serviceAccountKey.json.');
  }

  if (!privateKey.includes('-----BEGIN PRIVATE KEY-----') || !privateKey.includes('-----END PRIVATE KEY-----')) {
    throw configurationError('FIREBASE_PRIVATE_KEY doit être une clé PEM complète.');
  }

  return {
    credential: createCredential({ projectId: effectiveProjectId, clientEmail, privateKey }, 'des variables d’environnement'),
    projectId: effectiveProjectId,
    source: 'variables d’environnement',
  };
}

function validateFirebaseConfiguration() {
  getFirebaseCredentialConfiguration();
}

function initializeFirebase() {
  if (db) return;

  try {
    const { credential, projectId, source } = getFirebaseCredentialConfiguration();
    const options = {
      projectId,
      storageBucket: `${projectId}.firebasestorage.app`,
    };
    if (credential) options.credential = credential;
    admin.initializeApp(options);

    db = admin.firestore();
    auth = admin.auth();
    storage = admin.storage();
    messaging = admin.messaging();

    logger.info(`✅ Firebase Admin SDK initialized (project: ${projectId}, source: ${source})`);
  } catch (error) {
    logger.error('❌ Firebase initialization failed:', error.message);
    throw error;
  }
}

function getDb() {
  if (!db) {
    initializeFirebase();
  }
  return db;
}

function getAuth() {
  if (!auth) {
    initializeFirebase();
  }
  return auth;
}

function getStorage() {
  if (!storage) {
    initializeFirebase();
  }
  return storage;
}

function getMessaging() {
  if (!messaging) {
    initializeFirebase();
  }
  return messaging;
}

module.exports = {
  initializeFirebase,
  getDb,
  getAuth,
  getStorage,
  getMessaging,
  validateFirebaseConfiguration,
  getFirebaseCredentialConfiguration,
  assertTestProjectIsolated,
};
