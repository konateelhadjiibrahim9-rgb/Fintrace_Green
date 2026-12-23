const admin = require('firebase-admin');
const { initializeFirestore } = require('firebase-admin/firestore');
const path = require('path');
const fs = require('fs');
const https = require('https');
const dotenv = require('dotenv');
const { HttpsProxyAgent } = require('https-proxy-agent');
const logger = require('../utils/logger');

// Scripts executed directly (rather than through src/index.js) need the same
// credential source as the HTTP server. The file remains ignored by Git.
dotenv.config({ path: path.join(__dirname, '..', '..', '.env') });

let db;
let auth;
let storage;
let messaging;

const PRODUCTION_PROJECT_ID = 'fintrace-green-pro';
const STAGING_PROJECT_ID = 'fintrace-green-staging';

function configurationError(message) {
  return new Error(`Configuration Firebase invalide : ${message}`);
}

function getFirebaseHttpAgent() {
  const proxyUrl = process.env.HTTPS_PROXY || process.env.https_proxy ||
    process.env.HTTP_PROXY || process.env.http_proxy;
  return proxyUrl ? new HttpsProxyAgent(proxyUrl) : undefined;
}

function configureStagingFirestoreProxy(httpAgent) {
  const isStagingEnvironment =
    process.env.NODE_ENV === 'staging' || process.env.FINTRACE_ENV === 'staging';

  if (!httpAgent || !isStagingEnvironment) return;

  // google-gax's REST fallback uses node-fetch, which does not consume the
  // Admin SDK httpAgent option. node-fetch delegates to https.globalAgent
  // when no per-request agent is provided. Scope this bridge to the explicit
  // staging environment so direct production and Emulator Suite processes
  // keep their native transports.
  https.globalAgent = httpAgent;
}

function createCredential(serviceAccount, source, httpAgent) {
  try {
    // Firebase Admin's token client does not automatically inherit proxy
    // environment variables. Passing the agent to cert keeps Docker-based
    // staging/CI egress working without changing direct production traffic.
    return admin.credential.cert(serviceAccount, httpAgent);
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
  const isStagingEnvironment =
    process.env.NODE_ENV === 'staging' || process.env.FINTRACE_ENV === 'staging';
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const useEmulators = isTestEnvironment
    && Boolean(process.env.FIRESTORE_EMULATOR_HOST)
    && Boolean(process.env.FIREBASE_AUTH_EMULATOR_HOST);

  // A backend test process must fail closed. It must never inherit the
  // historical production fallback or silently write to the live project.
  if (isTestEnvironment) assertTestProjectIsolated(projectId);

  if (isStagingEnvironment && projectId !== STAGING_PROJECT_ID) {
    throw configurationError(
      `le staging exige FIREBASE_PROJECT_ID=${STAGING_PROJECT_ID}.`,
    );
  }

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

  const effectiveProjectId = projectId || (
    isStagingEnvironment ? STAGING_PROJECT_ID : PRODUCTION_PROJECT_ID
  );
  const keyFilePath = process.env.FIREBASE_SERVICE_ACCOUNT_PATH
    ? path.resolve(process.env.FIREBASE_SERVICE_ACCOUNT_PATH)
    : path.join(__dirname, '..', '..', 'serviceAccountKey.json');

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
    if (isStagingEnvironment && serviceAccount.project_id !== STAGING_PROJECT_ID) {
      throw configurationError(
        'les credentials staging doivent correspondre à fintrace-green-staging.',
      );
    }

    const httpAgent = getFirebaseHttpAgent();
    return {
      credential: createCredential(serviceAccount, 'serviceAccountKey.json', httpAgent),
      projectId: serviceAccount.project_id,
      source: 'serviceAccountKey.json',
      httpAgent,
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

  const httpAgent = getFirebaseHttpAgent();
  return {
    credential: createCredential({ projectId: effectiveProjectId, clientEmail, privateKey }, 'des variables d’environnement', httpAgent),
    projectId: effectiveProjectId,
    source: 'variables d’environnement',
    httpAgent,
  };
}

function validateFirebaseConfiguration() {
  getFirebaseCredentialConfiguration();
}

function initializeFirebase() {
  if (db) return;

  try {
    const { credential, projectId, source, httpAgent } = getFirebaseCredentialConfiguration();
    const options = {
      projectId,
      storageBucket: `${projectId}.firebasestorage.app`,
    };
    if (credential) options.credential = credential;
    if (httpAgent) options.httpAgent = httpAgent;
    const firebaseApp = admin.initializeApp(options);

    // gRPC does not traverse the Docker Desktop proxy used by this Windows
    // environment. Prefer the officially supported REST transport only when
    // an explicit proxy agent is configured; direct deployments and local
    // emulators keep the default gRPC transport.
    if (httpAgent) {
      configureStagingFirestoreProxy(httpAgent);
      db = initializeFirestore(firebaseApp, { preferRest: true });
    } else {
      db = admin.firestore(firebaseApp);
    }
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
  getFirebaseHttpAgent,
};
