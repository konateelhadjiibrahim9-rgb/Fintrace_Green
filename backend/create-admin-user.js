/**
 * Script pour créer l'utilisateur admin manquant dans Firestore
 */
const admin = require('firebase-admin');
const path = require('path');

// Initialiser Firebase Admin
const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function createAdminUser() {
  try {
    // UID de l'utilisateur superadmin (à adapter selon ton Auth)
    const adminUid = 'superadmin'; // ou l'UID réel de l'utilisateur
    
    // Vérifier si l'utilisateur existe dans Auth
    try {
      const userRecord = await admin.auth().getUserByEmail('superadmin@fintrace.com');
      console.log('✅ Utilisateur trouvé dans Auth:', userRecord.uid);
      
      // Créer le document utilisateur dans Firestore
      await db.collection('users').doc(userRecord.uid).set({
        uid: userRecord.uid,
        email: userRecord.email || 'superadmin@fintrace.com',
        displayName: 'Super Administrateur',
        role: 'admin',
        subscription: 'premium',
        subscriptionStatus: 'active',
        isActive: true,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        lastLoginAt: admin.firestore.FieldValue.serverTimestamp(),
        stats: {
          totalTransactions: 0,
          lastActivity: admin.firestore.FieldValue.serverTimestamp()
        }
      });
      
      console.log('✅ Document utilisateur créé dans Firestore');
    } catch (error) {
      console.log('⚠️ Utilisateur non trouvé dans Auth, création d\'un nouvel admin...');
      
      // Créer un nouvel utilisateur admin
      const newUser = await admin.auth().createUser({
        email: 'superadmin@fintrace.com',
        password: 'Admin123!',
        displayName: 'Super Administrateur',
        emailVerified: true
      });
      
      console.log('✅ Utilisateur créé dans Auth:', newUser.uid);
      
      // Créer le document Firestore
      await db.collection('users').doc(newUser.uid).set({
        uid: newUser.uid,
        email: 'superadmin@fintrace.com',
        displayName: 'Super Administrateur',
        role: 'admin',
        subscription: 'premium',
        subscriptionStatus: 'active',
        isActive: true,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        lastLoginAt: admin.firestore.FieldValue.serverTimestamp(),
        stats: {
          totalTransactions: 0,
          lastActivity: admin.firestore.FieldValue.serverTimestamp()
        }
      });
      
      console.log('✅ Document utilisateur créé dans Firestore');
    }
    
    console.log('\n🎉 Utilisateur admin créé avec succès !');
    console.log('Email: superadmin@fintrace.com');
    console.log('Mot de passe: Admin123!');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  } finally {
    process.exit(0);
  }
}

createAdminUser();
