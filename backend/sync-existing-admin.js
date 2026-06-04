/**
 * Script pour synchroniser un utilisateur existant dans Auth vers Firestore
 */
const admin = require('firebase-admin');

// Initialiser Firebase Admin
const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function syncExistingAdmin() {
  try {
    // Email de l'administrateur existant
    const adminEmail = 'admin@fintrace.ci';
    
    // Récupérer l'utilisateur depuis Firebase Auth
    const userRecord = await admin.auth().getUserByEmail(adminEmail);
    console.log('✅ Utilisateur trouvé dans Auth:', userRecord.uid);
    console.log('   Email:', userRecord.email);
    console.log('   Display Name:', userRecord.displayName || 'Non défini');
    
    // Vérifier si le document existe déjà dans Firestore
    const userDoc = await db.collection('users').doc(userRecord.uid).get();
    
    if (userDoc.exists) {
      console.log('⚠️ Document utilisateur existe déjà dans Firestore');
      console.log('   Données actuelles:', userDoc.data());
    } else {
      // Créer le document utilisateur dans Firestore
      await db.collection('users').doc(userRecord.uid).set({
        uid: userRecord.uid,
        email: userRecord.email,
        displayName: userRecord.displayName || 'Administrateur',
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
      
      console.log('✅ Document utilisateur créé dans Firestore avec succès !');
    }
    
    console.log('\n🎉 Synchronisation terminée !');
    console.log('Vous pouvez maintenant vous connecter avec:', adminEmail);
    
  } catch (error) {
    if (error.code === 'auth/user-not-found') {
      console.error('❌ Utilisateur non trouvé dans Firebase Auth');
      console.error('   Email:', 'admin@fintrace.ci');
    } else {
      console.error('❌ Erreur:', error.message);
    }
  } finally {
    process.exit(0);
  }
}

syncExistingAdmin();
