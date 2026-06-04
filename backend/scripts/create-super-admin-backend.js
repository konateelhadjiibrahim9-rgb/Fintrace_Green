/**
 * Script de création du Super Admin dans la collection 'admins' pour le backend
 * Utilise Firebase Admin SDK
 */

const admin = require('firebase-admin');
const bcrypt = require('bcrypt');
const fs = require('fs');
const path = require('path');

// Charger les credentials Firebase
const keyFilePath = path.join(__dirname, '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

// Initialiser Firebase Admin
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

// Permissions complètes pour le Super Admin
const FULL_PERMISSIONS = {
  users: { view: true, create: true, edit: true, delete: true },
  admins: { view: true, create: true, edit: true, delete: true },
  transactions: { view: true, create: true, edit: true, delete: true },
  analytics: { view: true, export: true },
  subscriptions: { view: true, manage: true },
  settings: { view: true, edit: true },
  audit: { view: true },
  support: { view: true, respond: true }
};

async function createSuperAdminBackend() {
  try {
    console.log('🔐 Création du Super Admin dans la collection admins...');
    console.log('📧 Email:', SUPER_ADMIN.email);
    console.log('');

    // 1. Vérifier/créer dans Firebase Auth
    let userRecord;
    let uid;
    try {
      userRecord = await auth.getUserByEmail(SUPER_ADMIN.email);
      uid = userRecord.uid;
      console.log('ℹ️  Utilisateur trouvé dans Firebase Auth:', uid);
      
      // Mettre à jour le mot de passe
      await auth.updateUser(uid, {
        password: SUPER_ADMIN.password,
        displayName: SUPER_ADMIN.fullName,
      });
      console.log('✅ Mot de passe mis à jour dans Firebase Auth');
    } catch (error) {
      if (error.code === 'auth/user-not-found') {
        console.log('ℹ️  Création dans Firebase Auth...');
        userRecord = await auth.createUser({
          email: SUPER_ADMIN.email,
          password: SUPER_ADMIN.password,
          displayName: SUPER_ADMIN.fullName,
        });
        uid = userRecord.uid;
        console.log('✅ Utilisateur créé dans Firebase Auth:', uid);
      } else {
        throw error;
      }
    }

    // 2. Générer le hash du mot de passe pour le backend
    const saltRounds = 10;
    const passwordHash = await bcrypt.hash(SUPER_ADMIN.password, saltRounds);
    console.log('✅ Hash du mot de passe généré');

    // 3. Créer/mettre à jour dans la collection 'admins'
    const now = new Date();
    const adminProfile = {
      uid: uid,
      email: SUPER_ADMIN.email,
      fullName: SUPER_ADMIN.fullName,
      phoneNumber: SUPER_ADMIN.phoneNumber || null,
      profileImage: null,
      role: 'superadmin',
      isAdmin: true,
      isActive: true,
      status: 'active',
      passwordHash: passwordHash, // Hash bcrypt pour validation backend
      permissions: FULL_PERMISSIONS,
      lastLoginAt: now,
      createdAt: now,
      updatedAt: now,
      createdBy: 'system',
      updatedBy: 'system',
      metadata: {
        platform: 'backend',
        source: 'backend_script'
      }
    };

    await db.collection('admins').doc(uid).set(adminProfile, { merge: true });
    console.log('✅ Document créé/mis à jour dans collection admins');

    // 4. Supprimer de la collection users s'il existe là (pour éviter les doublons)
    try {
      const userDoc = await db.collection('users').doc(uid).get();
      if (userDoc.exists) {
        await db.collection('users').doc(uid).delete();
        console.log('✅ Document supprimé de la collection users (éviter doublon)');
      }
    } catch (e) {
      // Ignorer si pas trouvé
    }

    // 5. Définir les custom claims
    await auth.setCustomUserClaims(uid, {
      role: 'superadmin',
      admin: true,
    });
    console.log('✅ Custom claims définis');

    console.log('');
    console.log('✅✅✅ SUPER ADMIN CONFIGURÉ AVEC SUCCÈS ! ✅✅✅');
    console.log('');
    console.log('📋 Identifiants:');
    console.log('   Email    :', SUPER_ADMIN.email);
    console.log('   Password :', SUPER_ADMIN.password);
    console.log('   UID      :', uid);
    console.log('   Role     : superadmin');
    console.log('   Collection: admins');
    console.log('');
    console.log('🔗 URL:', 'https://fintrace-admin.onrender.com');

  } catch (error) {
    console.error('❌ Erreur:', error.message);
    console.error(error.stack);
    process.exit(1);
  } finally {
    await admin.app().delete();
  }
}

createSuperAdminBackend();
