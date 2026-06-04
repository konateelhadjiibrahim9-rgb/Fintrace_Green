/**
 * Script d'initialisation des collections Firestore pour l'unicité
 * 
 * Ce script crée les collections nécessaires pour garantir l'unicité
 * des emails et numéros de téléphone dans le système.
 * 
 * Usage: node backend/scripts/init-firestore-indexes.js
 *        node backend/scripts/init-firestore-indexes.js --migrate
 */

const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');

// Initialiser Firebase Admin avec la même config que le backend
let credential;
const projectId = process.env.FIREBASE_PROJECT_ID || 'fintracegreen-e803a';

// Option 1: Fichier serviceAccountKey.json (recommandé)
const keyFilePath = path.join(__dirname, '..', 'serviceAccountKey.json');
if (fs.existsSync(keyFilePath)) {
  const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
  credential = admin.credential.cert(serviceAccount);
  console.log('🔑 Using serviceAccountKey.json');
}
// Option 2: Variables d'environnement
else if (process.env.FIREBASE_CLIENT_EMAIL && process.env.FIREBASE_PRIVATE_KEY) {
  credential = admin.credential.cert({
    projectId,
    clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
    privateKey: process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
  });
  console.log('🔑 Using environment variables');
}
// Aucune config trouvée
else {
  console.error('❌ Aucune configuration Firebase trouvée!');
  console.error('   Option 1: Placez serviceAccountKey.json dans backend/');
  console.error('   Option 2: Définissez FIREBASE_CLIENT_EMAIL et FIREBASE_PRIVATE_KEY dans .env');
  console.error('');
  console.error('   Pour obtenir serviceAccountKey.json:');
  console.error('   1. Allez sur https://console.firebase.google.com/project/fintracegreen-e803a/settings/serviceaccounts/adminsdk');
  console.error('   2. Cliquez "Générer une nouvelle clé privée"');
  console.error('   3. Placez le fichier téléchargé dans backend/serviceAccountKey.json');
  process.exit(1);
}

admin.initializeApp({
  credential,
  storageBucket: `${projectId}.firebasestorage.app`,
});

const db = admin.firestore();

/**
 * Crée les collections d'unicité
 */
async function initializeUniquenessCollections() {
  console.log('🔧 Initialisation des collections d\'unicité...\n');

  try {
    // Collection pour les emails uniques
    console.log('📧 Création de la collection uniqueEmails...');
    const emailDoc = db.collection('uniqueEmails').doc('_metadata');
    await emailDoc.set({
      description: 'Collection pour garantir l\'unicité des emails',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      version: '1.0',
    });
    console.log('✅ Collection uniqueEmails initialisée\n');

    // Collection pour les téléphones uniques
    console.log('📱 Création de la collection uniquePhones...');
    const phoneDoc = db.collection('uniquePhones').doc('_metadata');
    await phoneDoc.set({
      description: 'Collection pour garantir l\'unicité des numéros de téléphone',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      version: '1.0',
    });
    console.log('✅ Collection uniquePhones initialisée\n');

    // Créer des index Firestore pour les requêtes fréquentes
    console.log('📊 Création des index Firestore...');
    console.log('⚠️  Note: Les index doivent être créés via la console Firebase ou le CLI');
    console.log('⚠️  Commande suggérée: firebase firestore:indexes\n');

    // Afficher les index recommandés
    const recommendedIndexes = [
      {
        collection: 'users',
        fields: ['email'],
        order: 'ASC',
      },
      {
        collection: 'users',
        fields: ['phoneNumber'],
        order: 'ASC',
      },
      {
        collectionGroup: 'mobileMoneyAccounts',
        fields: ['phoneNumber'],
        order: 'ASC',
      },
    ];

    console.log('\n📋 Index recommandés:');
    recommendedIndexes.forEach((index, i) => {
      console.log(`  ${i + 1}. Collection: ${index.collection || index.collectionGroup}`);
      console.log(`     Champ: ${index.fields.join(', ')}`);
      console.log(`     Ordre: ${index.order}\n`);
    });

    console.log('✅ Initialisation terminée avec succès !\n');
    console.log('📝 Pour créer les index, exécutez:');
    console.log('   firebase firestore:indexes\n');

  } catch (error) {
    console.error('❌ Erreur lors de l\'initialisation:', error);
    process.exit(1);
  }
}

/**
 * Migre les données existantes vers les collections d'unicité
 */
async function migrateExistingData() {
  console.log('🔄 Migration des données existantes...\n');

  try {
    const usersSnapshot = await db.collection('users').get();

    if (usersSnapshot.empty) {
      console.log('ℹ️  Aucun utilisateur à migrer');
      return;
    }

    console.log(`📊 ${usersSnapshot.size} utilisateur(s) trouvé(s)\n`);

    let migrated = 0;
    let skipped = 0;

    for (const doc of usersSnapshot.docs) {
      const userData = doc.data();
      const userId = doc.id;

      try {
        // Migrer l'email
        if (userData.email) {
          const normalizedEmail = userData.email.toLowerCase().trim();
          const emailDoc = db.collection('uniqueEmails').doc(normalizedEmail);
          
          const existingEmail = await emailDoc.get();
          if (!existingEmail.exists) {
            await emailDoc.set({
              userId,
              email: normalizedEmail,
              registeredAt: userData.createdAt || admin.firestore.FieldValue.serverTimestamp(),
            });
            migrated++;
          } else {
            console.log(`⚠️  Email déjà utilisé: ${normalizedEmail} (user: ${userId})`);
            skipped++;
          }
        }

        // Migrer le téléphone
        if (userData.phoneNumber) {
          const normalizedPhone = userData.phoneNumber.replace(/[\s\-\(\)]/g, '');
          const phoneDoc = db.collection('uniquePhones').doc(normalizedPhone);
          
          const existingPhone = await phoneDoc.get();
          if (!existingPhone.exists) {
            await phoneDoc.set({
              userId,
              phoneNumber: normalizedPhone,
              registeredAt: userData.createdAt || admin.firestore.FieldValue.serverTimestamp(),
            });
            migrated++;
          } else {
            console.log(`⚠️  Téléphone déjà utilisé: ${normalizedPhone} (user: ${userId})`);
            skipped++;
          }
        }

        // Migrer les téléphones des comptes Mobile Money
        const mmAccountsSnapshot = await db
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyAccounts')
          .get();

        for (const mmDoc of mmAccountsSnapshot.docs) {
          const mmData = mmDoc.data();
          if (mmData.phoneNumber) {
            const normalizedPhone = mmData.phoneNumber.replace(/[\s\-\(\)]/g, '');
            const phoneDoc = db.collection('uniquePhones').doc(normalizedPhone);
            
            const existingPhone = await phoneDoc.get();
            if (!existingPhone.exists) {
              await phoneDoc.set({
                userId,
                phoneNumber: normalizedPhone,
                type: 'mobileMoneyAccount',
                registeredAt: mmData.createdAt || admin.firestore.FieldValue.serverTimestamp(),
              });
              migrated++;
            } else {
              console.log(`⚠️  Téléphone MM déjà utilisé: ${normalizedPhone} (user: ${userId})`);
              skipped++;
            }
          }
        }

      } catch (error) {
        console.error(`❌ Erreur migration user ${userId}:`, error.message);
      }
    }

    console.log(`\n✅ Migration terminée:`);
    console.log(`   - Migrés: ${migrated}`);
    console.log(`   - Ignorés (déjà existants): ${skipped}\n`);

  } catch (error) {
    console.error('❌ Erreur lors de la migration:', error);
    process.exit(1);
  }
}

// Exécution principale
async function main() {
  const args = process.argv.slice(2);
  const shouldMigrate = args.includes('--migrate');

  console.log('🚀 Script d\'initialisation Firestore - FinTrace Green\n');

  await initializeUniquenessCollections();

  if (shouldMigrate) {
    console.log('⚠️  Mode migration activé\n');
    await migrateExistingData();
  } else {
    console.log('💡 Pour migrer les données existantes, ajoutez --migrate');
    console.log('   Exemple: node scripts/init-firestore-indexes.js --migrate\n');
  }

  process.exit(0);
}

main();
