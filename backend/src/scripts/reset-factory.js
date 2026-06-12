const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');

// Configuration Firebase
const projectId = 'fintracegreen-e803a';
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');

let serviceAccount;

// Charger la clé de service
if (fs.existsSync(keyFilePath)) {
  serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
  console.log('🔑 Using firebase-service-account.json');
} else {
  console.error('❌ firebase-service-account.json not found');
  console.error('   Expected path:', keyFilePath);
  process.exit(1);
}

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: projectId,
});

const db = admin.firestore();
const auth = admin.auth();

// Collections à nettoyer
const collectionsToClean = ['users', 'transactions', 'accounts', 'subscriptions', 'mobileMoneyAccounts', 'mobileMoneyTransactions'];

async function resetFactory() {
  console.log('🧪 RESET FACTORY - Nettoyage complet des données');
  console.log('='.repeat(60));
  console.log('');

  try {
    // 1. Nettoyer les collections Firestore
    console.log('📦 Nettoyage des collections Firestore...');
    let totalDocumentsDeleted = 0;

    for (const collectionName of collectionsToClean) {
      try {
        console.log(`   🔍 Collection: ${collectionName}`);
        
        const snapshot = await db.collection(collectionName).get();
        const count = snapshot.size;
        
        if (count === 0) {
          console.log(`   ✅ ${collectionName}: déjà vide (0 documents)`);
          continue;
        }

        // Supprimer tous les documents
        const batch = db.batch();
        snapshot.docs.forEach((doc) => {
          batch.delete(doc.ref);
        });

        await batch.commit();
        console.log(`   ✅ ${collectionName}: ${count} documents supprimés`);
        totalDocumentsDeleted += count;
      } catch (error) {
        console.log(`   ⚠️ ${collectionName}: erreur - ${error.message}`);
      }
    }

    console.log(`   📊 Total documents supprimés: ${totalDocumentsDeleted}`);
    console.log('');

    // 2. Nettoyer les utilisateurs Firebase Auth
    console.log('👤 Nettoyage des utilisateurs Firebase Auth...');
    try {
      const listUsersResult = await auth.listUsers();
      const users = listUsersResult.users;
      const userCount = users.length;

      if (userCount === 0) {
        console.log('   ✅ Firebase Auth: déjà vide (0 utilisateurs)');
      } else {
        // Supprimer tous les utilisateurs
        for (const user of users) {
          try {
            await auth.deleteUser(user.uid);
            console.log(`   ✅ Utilisateur supprimé: ${user.email || user.uid}`);
          } catch (error) {
            console.log(`   ⚠️ Erreur suppression utilisateur ${user.uid}: ${error.message}`);
          }
        }
        console.log(`   📊 Total utilisateurs supprimés: ${userCount}`);
      }
    } catch (error) {
      console.log(`   ⚠️ Erreur Firebase Auth: ${error.message}`);
    }

    console.log('');

    // 3. Validation - Vérifier que les collections sont vides
    console.log('🔍 Validation - Vérification des collections...');
    let allEmpty = true;

    for (const collectionName of collectionsToClean) {
      try {
        const snapshot = await db.collection(collectionName).get();
        const count = snapshot.size;
        
        if (count === 0) {
          console.log(`   ✅ ${collectionName}: vide (0 documents)`);
        } else {
          console.log(`   ❌ ${collectionName}: ${count} documents restants`);
          allEmpty = false;
        }
      } catch (error) {
        console.log(`   ⚠️ ${collectionName}: erreur de vérification - ${error.message}`);
        allEmpty = false;
      }
    }

    // Vérifier Firebase Auth
    try {
      const listUsersResult = await auth.listUsers();
      const userCount = listUsersResult.users.length;
      
      if (userCount === 0) {
        console.log(`   ✅ Firebase Auth: vide (0 utilisateurs)`);
      } else {
        console.log(`   ❌ Firebase Auth: ${userCount} utilisateurs restants`);
        allEmpty = false;
      }
    } catch (error) {
      console.log(`   ⚠️ Erreur vérification Firebase Auth: ${error.message}`);
      allEmpty = false;
    }

    console.log('');
    console.log('='.repeat(60));
    if (allEmpty) {
      console.log('✅ RESET FACTORY TERMINÉ - Base de données vide');
    } else {
      console.log('⚠️ RESET FACTORY TERMINÉ - Certaines données restent');
    }
    console.log('='.repeat(60));

  } catch (error) {
    console.error('❌ Erreur lors du reset factory:', error);
    process.exit(1);
  }
}

// Exécuter le reset
resetFactory().then(() => {
  console.log('');
  console.log('🎯 Script terminé avec succès');
  process.exit(0);
}).catch((error) => {
  console.error('❌ Erreur fatale:', error);
  process.exit(1);
});
