const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');
const logger = require('../utils/logger');

let db;
let auth;
let storage;
let messaging;

function initializeFirebase() {
  try {
    let credential;
    const projectId = process.env.FIREBASE_PROJECT_ID || 'fintrace-green-pro';

    // Option 1: Fichier serviceAccountKey.json (recommandé)
    const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
    if (fs.existsSync(keyFilePath)) {
      const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
      credential = admin.credential.cert(serviceAccount);
      logger.info('🔑 Using serviceAccountKey.json');
    }
    // Option 2: Variables d'environnement
    else if (process.env.FIREBASE_CLIENT_EMAIL && process.env.FIREBASE_PRIVATE_KEY) {
      credential = admin.credential.cert({
        projectId,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
        privateKey: process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
      });
      logger.info('🔑 Using environment variables');
    }
    // Aucune config trouvée - Firebase désactivé
    else {
      logger.warn('⚠️  Firebase non configuré - Services Firebase désactivés');
      logger.warn('   Firestore utilisera un mode mock/sans connexion');
      return;
    }

    admin.initializeApp({
      credential,
      storageBucket: `${projectId}.firebasestorage.app`,
    });

    db = admin.firestore();
    auth = admin.auth();
    storage = admin.storage();
    messaging = admin.messaging();

    logger.info('✅ Firebase Admin SDK initialized (project: ' + projectId + ')');
  } catch (error) {
    logger.error('❌ Firebase initialization failed:', error.message);
    logger.warn('⚠️  Continuant sans Firebase - Services Firebase désactivés');
  }
}

function getDb() {
  if (!db) {
    logger.warn('⚠️  Firestore non initialisé - Firebase désactivé');
    throw new Error('Firestore non configuré - Firebase désactivé');
  }
  return db;
}

function getAuth() {
  if (!auth) {
    logger.warn('⚠️  Firebase Auth non initialisé - Firebase désactivé');
    throw new Error('Firebase Auth non configuré - Firebase désactivé');
  }
  return auth;
}

function getStorage() {
  if (!storage) {
    logger.warn('⚠️  Firebase Storage non initialisé - Firebase désactivé');
    throw new Error('Firebase Storage non configuré - Firebase désactivé');
  }
  return storage;
}

function getMessaging() {
  if (!messaging) {
    logger.warn('⚠️  Firebase Messaging non initialisé - Firebase désactivé');
    throw new Error('Firebase Messaging non configuré - Firebase désactivé');
  }
  return messaging;
}

module.exports = { initializeFirebase, getDb, getAuth, getStorage, getMessaging };
