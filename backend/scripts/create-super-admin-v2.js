/**
 * Script de création/mise à jour du compte Super Administrateur
 * Gère le cas où l'utilisateur existe déjà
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

const SUPER_ADMIN = {
  email: 'fintracegreen@gmail.com',
  password: 'FinTrace@SuperAdmin2026!',
  fullName: 'Super Administrateur',
  phoneNumber: '+2250160399390',
  role: 'superadmin'
};

async function createOrUpdateSuperAdmin() {
  try {
    console.log('🔐 Vérification du compte Super Administrateur...');
    console.log('📧 Email:', SUPER_ADMIN.email);
    console.log('');

    // Vérifier si l'utilisateur existe déjà dans Firebase Auth
    let userRecord;
    try {
      userRecord = await auth.getUserByEmail(SUPER_ADMIN.email);
      console.log('ℹ️  Utilisateur trouvé dans Firebase Auth:', userRecord.uid);
    } catch (error) {
      if (error.code === 'auth/user-not-found') {
        console.log('ℹ️  Utilisateur non trouvé dans Firebase Auth, création...');
      } else {
        throw error;
      }
    }

    let uid;
    if (userRecord) {
      uid = userRecord.uid;
      // Mettre à jour le mot de passe si nécessaire
      await auth.updateUser(uid, {
        password: SUPER_ADMIN.password,
        displayName: SUPER_ADMIN.fullName,
        phoneNumber: SUPER_ADMIN.phoneNumber,
      });
      console.log('✅ Mot de passe mis à jour dans Firebase Auth');
    } else {
      // Créer l'utilisateur dans Firebase Auth
      userRecord = await auth.createUser({
        email: SUPER_ADMIN.email,
        password: SUPER_ADMIN.password,
        displayName: SUPER_ADMIN.fullName,
        phoneNumber: SUPER_ADMIN.phoneNumber,
      });
      uid = userRecord.uid;
      console.log('✅ Utilisateur créé dans Firebase Auth');
    }

    // Créer/mettre à jour le document dans Firestore
    const now = new Date().toISOString();
    const userProfile = {
      uid,
      email: SUPER_ADMIN.email,
      fullName: SUPER_ADMIN.fullName,
      phoneNumber: SUPER_ADMIN.phoneNumber,
      profileImage: null,
      role: 'superadmin',
      status: 'active',
      subscription: 'premium',
      emailVerified: true,
      phoneVerified: true,
      verificationStatus: 'verified',
      createdAt: now,
      updatedAt: now,
      lastLoginAt: now,
      metadata: {
        platform: 'admin',
        registrationSource: 'admin_script',
      },
    };

    await db.collection('users').doc(uid).set(userProfile, { merge: true });
    console.log('✅ Profil créé/mis à jour dans Firestore');

    // Définir les custom claims pour le rôle superadmin
    await auth.setCustomUserClaims(uid, {
      role: 'superadmin',
      admin: true,
    });
    console.log('✅ Custom claims définis (role: superadmin)');

    console.log('');
    console.log('✅ Compte Super Administrateur configuré avec succès !');
    console.log('');
    console.log('📋 Identifiants de connexion :');
    console.log('   Email :', SUPER_ADMIN.email);
    console.log('   Mot de passe :', SUPER_ADMIN.password);
    console.log('   Rôle : Super Administrateur');
    console.log('');
    console.log('🔗 URL du panel admin : http://localhost:3001');
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    console.error(error.stack);
    process.exit(1);
  } finally {
    await admin.app().delete();
  }
}

createOrUpdateSuperAdmin();
