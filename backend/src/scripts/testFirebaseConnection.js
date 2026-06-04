const admin = require('firebase-admin');
const logger = require('../utils/logger');

// Test de connexion Firebase avec variables d'environnement
async function testFirebaseConnection() {
  try {
    console.log('🔍 Test de connexion Firebase...');
    console.log('📋 Variables d\'environnement:');
    console.log(`   FIREBASE_PROJECT_ID: ${process.env.FIREBASE_PROJECT_ID}`);
    console.log(`   FIREBASE_CLIENT_EMAIL: ${process.env.FIREBASE_CLIENT_EMAIL ? '✅ Configuré' : '❌ Manquant'}`);
    console.log(`   FIREBASE_PRIVATE_KEY: ${process.env.FIREBASE_PRIVATE_KEY ? '✅ Configuré' : '❌ Manquant'}`);
    
    // Initialiser avec variables d'environnement
    if (process.env.FIREBASE_CLIENT_EMAIL && process.env.FIREBASE_PRIVATE_KEY) {
      const credential = admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
        privateKey: process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
      });
      
      admin.initializeApp({
        credential,
        projectId: process.env.FIREBASE_PROJECT_ID
      });
      
      const db = admin.firestore();
      
      // Test de connexion
      console.log('🔗 Test de connexion à Firestore...');
      const testDoc = await db.collection('system').doc('connection_test').get();
      
      if (testDoc.exists) {
        console.log('✅ Connexion Firebase réussie !');
        console.log(`📊 Document trouvé: ${testDoc.id}`);
      } else {
        console.log('✅ Connexion Firebase réussie !');
        console.log('📝 Création du document de test...');
        await db.collection('system').doc('connection_test').set({
          connected: true,
          timestamp: new Date(),
          project: process.env.FIREBASE_PROJECT_ID
        });
        console.log('✅ Document de test créé avec succès !');
      }
      
      // Lister les collections
      console.log('📋 Vérification des collections...');
      const collections = await db.listCollections();
      console.log(`📁 Collections trouvées: ${collections.length}`);
      collections.forEach(col => {
        console.log(`   - ${col.id}`);
      });
      
      return true;
    } else {
      console.log('❌ Variables d\'environnement manquantes');
      console.log('📋 Actions requises:');
      console.log('   1. Configurez FIREBASE_CLIENT_EMAIL');
      console.log('   2. Configurez FIREBASE_PRIVATE_KEY');
      console.log('   3. Ou placez serviceAccountKey.json dans backend/');
      return false;
    }
    
  } catch (error) {
    console.error('❌ Erreur de connexion Firebase:', error.message);
    return false;
  }
}

// Test avec fichier serviceAccountKey.json
async function testServiceAccountFile() {
  try {
    console.log('🔍 Test avec fichier serviceAccountKey.json...');
    
    const fs = require('fs');
    const path = require('path');
    const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
    
    if (fs.existsSync(keyFilePath)) {
      console.log('✅ Fichier serviceAccountKey.json trouvé');
      const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
      console.log(`📋 Project ID: ${serviceAccount.project_id}`);
      console.log(`📧 Client Email: ${serviceAccount.client_email}`);
      return true;
    } else {
      console.log('❌ Fichier serviceAccountKey.json non trouvé');
      console.log(`📂 Chemin recherché: ${keyFilePath}`);
      return false;
    }
  } catch (error) {
    console.error('❌ Erreur lecture serviceAccountKey.json:', error.message);
    return false;
  }
}

// Fonction principale
async function main() {
  console.log('🚀 Test de configuration Firebase - FinTrace Green');
  console.log('=====================================\n');
  
  // Test 1: Variables d'environnement
  const envTest = await testFirebaseConnection();
  
  console.log('\n');
  
  // Test 2: Fichier serviceAccountKey.json
  const fileTest = await testServiceAccountFile();
  
  console.log('\n📋 Résumé:');
  console.log(`   Variables d'environnement: ${envTest ? '✅' : '❌'}`);
  console.log(`   Fichier serviceAccountKey.json: ${fileTest ? '✅' : '❌'}`);
  
  if (envTest || fileTest) {
    console.log('\n🎉 Configuration Firebase valide !');
    console.log('📝 Prochaine étape: Exécuter migrateDatabase.js');
  } else {
    console.log('\n❌ Configuration Firebase invalide');
    console.log('📋 Actions requises:');
    console.log('   1. Générer Service Account depuis Firebase Console');
    console.log('   2. Configurer variables d\'environnement OU placer serviceAccountKey.json');
    console.log('   3. Relancer ce test');
  }
  
  console.log('\n🌐 Firebase Console: https://console.firebase.google.com/project/fintracegreen-e803a/overview');
}

// Exécuter si appelé directement
if (require.main === module) {
  main().catch(console.error);
}

module.exports = {
  testFirebaseConnection,
  testServiceAccountFile,
  main
};
