/**
 * Script pour migrer les admins vers Firebase Auth
 * Usage: node backend/src/scripts/migrateAdminsToFirebaseAuth.js
 */

const { initializeFirebase, getAuth, getDb } = require('../config/firebase');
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
    const auth = getAuth();
    const db = getDb();

    console.log('\n📥 Récupération des admins depuis Firestore...\n');

    // Récupérer les admins depuis la collection admins
    const adminsSnapshot = await db.collection('admins').get();
    
    if (adminsSnapshot.empty) {
      console.log('⚠️  Aucun admin trouvé dans la collection admins.');
      rl.close();
      process.exit(0);
    }

    console.log(`📊 ${adminsSnapshot.size} admins trouvés:\n`);

    for (const adminDoc of adminsSnapshot.docs) {
      const adminData = adminDoc.data();
      const email = adminData.email;
      const password = adminData.password || adminData.passwordHash;

      console.log(`🔄 Traitement de l'admin: ${email}`);

      try {
        // Vérifier si l'utilisateur existe déjà dans Firebase Auth
        let userRecord;
        try {
          userRecord = await auth.getUserByEmail(email);
          console.log(`   ℹ️  Utilisateur existe déjà dans Firebase Auth (UID: ${userRecord.uid})`);
        } catch (error) {
          if (error.code === 'auth/user-not-found') {
            // Créer l'utilisateur dans Firebase Auth
            console.log(`   🔑 Création de l'utilisateur Firebase Auth...`);
            userRecord = await auth.createUser({
              email,
              password,
              displayName: adminData.fullName || adminData.displayName || email.split('@')[0],
            });
            console.log(`   ✅ Utilisateur créé (UID: ${userRecord.uid})`);
          } else {
            throw error;
          }
        }

        // Mettre à jour le document Firestore avec le Firebase UID
        await adminDoc.ref.update({
          firebaseUid: userRecord.uid,
          migratedToFirebaseAuth: true,
          migratedAt: new Date().toISOString(),
        });

        // Créer ou mettre à jour dans la collection users avec le rôle admin
        const userDoc = await db.collection('users').doc(userRecord.uid).get();
        if (!userDoc.exists) {
          await db.collection('users').doc(userRecord.uid).set({
            uid: userRecord.uid,
            email,
            fullName: adminData.fullName || adminData.displayName || email.split('@')[0],
            role: adminData.role || 'admin',
            status: adminData.status || 'active',
            isActive: true,
            createdAt: adminData.createdAt || new Date().toISOString(),
            updatedAt: new Date().toISOString(),
            lastLoginAt: adminData.lastLoginAt || null,
            loginCount: adminData.loginCount || 0,
            migratedFromAdmins: true,
            migratedAt: new Date().toISOString(),
          });
          console.log(`   ✅ Document users créé`);
        } else {
          await userDoc.ref.update({
            role: adminData.role || 'admin',
            migratedFromAdmins: true,
            migratedAt: new Date().toISOString(),
          });
          console.log(`   ✅ Document users mis à jour`);
        }

        console.log(`   ✅ Migration réussie pour ${email}\n`);
      } catch (error) {
        console.error(`   ❌ Erreur lors de la migration de ${email}:`, error.message);
        console.log('');
      }
    }

    console.log('✅ Migration terminée.');
    rl.close();
    process.exit(0);
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    rl.close();
    process.exit(1);
  }
}

migrateAdmins();
