/**
 * Script de migration des admins vers Firebase Auth
 * 
 * Ce script:
 * 1. Lit les admins depuis Firestore (collections admins et admin_users)
 * 2. Crée les comptes correspondants dans Firebase Auth
 * 3. Met à jour les documents Firestore avec l'UID Firebase Auth
 * 
 * Usage: node backend/src/scripts/migrateAdminsToFirebaseAuth.js
 */

const admin = require('firebase-admin');
const { initializeFirebase, getDb, getAuth } = require('../config/firebase');
const bcrypt = require('bcryptjs');
const readline = require('readline');

const rl = readline.createInterface({
  input: process.stdin,
  output: process.stdout
});

function question(query) {
  return new Promise(resolve => rl.question(query, resolve));
}

async function migrateAdmins() {
  try {
    console.log('🔧 Initialisation Firebase...');
    initializeFirebase();
    const db = getDb();
    const auth = getAuth();

    console.log('\n⚠️  AVERTISSEMENT: Ce script va créer des comptes Firebase Auth pour les admins.');
    console.log('   Les mots de passe doivent être fournis pour chaque admin.');
    console.log('   Assurez-vous d\'avoir les mots de passe actuels des admins.\n');
    
    const confirm = await question('Continuer? (oui/non): ');
    if (confirm.toLowerCase() !== 'oui') {
      console.log('❌ Migration annulée.');
      rl.close();
      process.exit(0);
    }

    // 1. Récupérer les admins depuis Firestore
    console.log('\n📥 Récupération des admins depuis Firestore...');
    
    const adminsSnapshot = await db.collection('admins').get();
    const adminUsersSnapshot = await db.collection('admin_users').get();
    
    const allAdmins = [];
    
    adminsSnapshot.forEach(doc => {
      allAdmins.push({ id: doc.id, collection: 'admins', ...doc.data() });
    });
    
    adminUsersSnapshot.forEach(doc => {
      allAdmins.push({ id: doc.id, collection: 'admin_users', ...doc.data() });
    });

    console.log(`📊 ${allAdmins.length} admins trouvés dans Firestore`);

    if (allAdmins.length === 0) {
      console.log('⚠️  Aucun admin trouvé. Migration terminée.');
      rl.close();
      process.exit(0);
    }

    // 2. Traiter chaque admin
    let successCount = 0;
    let skipCount = 0;
    let errorCount = 0;

    for (const adminData of allAdmins) {
      console.log(`\n👤 Traitement de: ${adminData.email} (${adminData.fullName || 'N/A'})`);
      
      try {
        // Vérifier si l'utilisateur existe déjà dans Firebase Auth
        let userRecord;
        try {
          userRecord = await auth.getUserByEmail(adminData.email);
          console.log(`   ✅ Utilisateur déjà dans Firebase Auth (UID: ${userRecord.uid})`);
          
          // Mettre à jour le document Firestore avec l'UID Firebase Auth
          await db.collection(adminData.collection).doc(adminData.id).update({
            firebaseUid: userRecord.uid,
            migratedToAuth: true,
            migratedAt: new Date().toISOString()
          });
          
          console.log(`   ✅ Document Firestore mis à jour avec UID Firebase Auth`);
          successCount++;
          continue;
        } catch (error) {
          if (error.code !== 'auth/user-not-found') {
            throw error;
          }
          // Utilisateur n'existe pas, continuer avec création
        }

        // Demander le mot de passe
        const password = await question(`   🔑 Mot de passe pour ${adminData.email}: `);
        
        if (!password || password.length < 6) {
          console.log(`   ⚠️  Mot de passe invalide (min 6 caractères). Skipping...`);
          skipCount++;
          continue;
        }

        // Créer l'utilisateur dans Firebase Auth
        console.log(`   🔨 Création utilisateur Firebase Auth...`);
        userRecord = await auth.createUser({
          email: adminData.email,
          password: password,
          displayName: adminData.fullName || adminData.displayName || 'Admin',
          emailVerified: true, // Admins sont vérifiés par défaut
        });

        console.log(`   ✅ Utilisateur créé (UID: ${userRecord.uid})`);

        // Mettre à jour le document Firestore
        await db.collection(adminData.collection).doc(adminData.id).update({
          firebaseUid: userRecord.uid,
          migratedToAuth: true,
          migratedAt: new Date().toISOString()
        });

        console.log(`   ✅ Document Firestore mis à jour`);
        successCount++;

      } catch (error) {
        console.error(`   ❌ Erreur: ${error.message}`);
        errorCount++;
      }
    }

    // 3. Rapport final
    console.log('\n' + '='.repeat(50));
    console.log('📊 RAPPORT DE MIGRATION');
    console.log('='.repeat(50));
    console.log(`✅ Succès: ${successCount}`);
    console.log(`⏭️  Ignorés: ${skipCount}`);
    console.log(`❌ Erreurs: ${errorCount}`);
    console.log(`📊 Total: ${allAdmins.length}`);
    console.log('='.repeat(50));

    if (errorCount === 0) {
      console.log('\n🎉 Migration terminée avec succès!');
      console.log('💡 Prochaine étape: Mettre à jour l\'Admin Panel pour utiliser Firebase Auth côté client.');
    } else {
      console.log('\n⚠️  Migration terminée avec des erreurs. Vérifiez les logs ci-dessus.');
    }

    rl.close();
    process.exit(errorCount > 0 ? 1 : 0);

  } catch (error) {
    console.error('❌ Erreur fatale:', error);
    rl.close();
    process.exit(1);
  }
}

// Exécuter la migration
migrateAdmins();
