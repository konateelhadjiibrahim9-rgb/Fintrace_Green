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
    // Aucune config trouvée
    else {
      logger.error('❌ Aucune configuration Firebase trouvée!');
      logger.error('   Option 1: Placez serviceAccountKey.json dans backend/');
      logger.error('   Option 2: Définissez FIREBASE_CLIENT_EMAIL et FIREBASE_PRIVATE_KEY dans .env');
      logger.error('');
      logger.error('   Pour obtenir serviceAccountKey.json:');
      logger.error('   1. Allez sur https://console.firebase.google.com/project/fintrace-green-pro/settings/serviceaccounts/adminsdk');
      logger.error('   2. Cliquez "Générer une nouvelle clé privée"');
      logger.error('   3. Placez le fichier téléchargé dans backend/serviceAccountKey.json');
      process.exit(1);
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
    process.exit(1);
  }
}

function getDb() {
  console.error('[getDb] Called, db is:', db ? 'defined' : 'NULL/UNDEFINED');
  if (!db) throw new Error('Firestore not initialized');
  return db;
}

function getAuth() {
  if (!auth) throw new Error('Firebase Auth not initialized');
  return auth;
}

function getStorage() {
  if (!storage) throw new Error('Firebase Storage not initialized');
  return storage;
}

function getMessaging() {
  if (!messaging) throw new Error('Firebase Messaging not initialized');
  return messaging;
}

module.exports = { initializeFirebase, getDb, getAuth, getStorage, getMessaging };
