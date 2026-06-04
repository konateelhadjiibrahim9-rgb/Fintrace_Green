/**
 * Script de vérification du compte Super Administrateur
 */

const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Charger les credentials Firebase
const keyFilePath = path.join(__dirname, '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: serviceAccount.projectId,
});

const db = admin.firestore();
const auth = admin.auth();

const SUPER_ADMIN_EMAIL = 'fintracegreen@gmail.com';

async function verifySuperAdmin() {
  try {
    console.log('🔍 Vérification du compte Super Administrateur...');
    console.log('📧 Email:', SUPER_ADMIN_EMAIL);
    console.log('');

    // Vérifier dans Firebase Auth
    console.log('--- Firebase Auth ---');
    let userRecord;
    try {
      userRecord = await auth.getUserByEmail(SUPER_ADMIN_EMAIL);
      console.log('✅ Utilisateur trouvé dans Firebase Auth');
      console.log('   UID:', userRecord.uid);
      console.log('   Email:', userRecord.email);
      console.log('   Display Name:', userRecord.displayName);
      console.log('   Phone Number:', userRecord.phoneNumber);
      console.log('   Email Verified:', userRecord.emailVerified);
      console.log('   Custom Claims:', JSON.stringify(userRecord.customClaims, null, 2));
    } catch (error) {
      if (error.code === 'auth/user-not-found') {
        console.log('❌ Utilisateur non trouvé dans Firebase Auth');
      } else {
        throw error;
      }
    }

    // Vérifier dans Firestore
    console.log('');
    console.log('--- Firestore ---');
    if (userRecord) {
      const userDoc = await db.collection('users').doc(userRecord.uid).get();
      if (userDoc.exists) {
        const userData = userDoc.data();
        console.log('✅ Utilisateur trouvé dans Firestore');
        console.log('   UID:', userData.uid);
        console.log('   Email:', userData.email);
        console.log('   Full Name:', userData.fullName);
        console.log('   Phone Number:', userData.phoneNumber);
        console.log('   Role:', userData.role);
        console.log('   Status:', userData.status);
        console.log('   Subscription:', userData.subscription);
        console.log('   Verification Status:', userData.verificationStatus);
        console.log('   Created At:', userData.createdAt);
      } else {
        console.log('❌ Utilisateur non trouvé dans Firestore');
      }
    }

    console.log('');
    console.log('✅ Vérification terminée');
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    console.error(error.stack);
    process.exit(1);
  } finally {
    await admin.app().delete();
  }
}

verifySuperAdmin();
