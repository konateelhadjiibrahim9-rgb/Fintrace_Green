/**
 * Script pour identifier et corriger l'utilisateur actuellement connecté
 */
const admin = require('firebase-admin');

// Initialiser Firebase Admin
const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function fixCurrentUser() {
  try {
    // L'utilisateur créé précédemment (superadmin@fintrace.com)
    const newAdminEmail = 'superadmin@fintrace.com';
    const newAdminUid = '3ejHOGXE5CRmm8tRWvKVdYjEkB32';
    
    // L'ancien admin (admin@fintrace.ci)
    const oldAdminEmail = 'admin@fintrace.ci';
    const oldAdminUid = 'SByDvUsrJbNfm0J0YCVIsuYUEsp2';
    
    console.log('🔍 Vérification des utilisateurs...\n');
    
    // Vérifier le nouvel admin
    const newAdminDoc = await db.collection('users').doc(newAdminUid).get();
    console.log(`Nouvel admin (${newAdminEmail}):`);
    console.log(`  UID: ${newAdminUid}`);
    console.log(`  Existe dans Firestore: ${newAdminDoc.exists ? '✅' : '❌'}`);
    
    if (!newAdminDoc.exists) {
      console.log('  -> Création du document...');
      await db.collection('users').doc(newAdminUid).set({
        uid: newAdminUid,
        email: newAdminEmail,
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
      console.log('  ✅ Document créé !');
    }
    
    // Vérifier l'ancien admin
    const oldAdminDoc = await db.collection('users').doc(oldAdminUid).get();
    console.log(`\nAncien admin (${oldAdminEmail}):`);
    console.log(`  UID: ${oldAdminUid}`);
    console.log(`  Existe dans Firestore: ${oldAdminDoc.exists ? '✅' : '❌'}`);
    
    if (oldAdminDoc.exists) {
      console.log('  Données:', JSON.stringify(oldAdminDoc.data(), null, 2));
    }
    
    // Lister tous les utilisateurs pour déboguer
    console.log('\n📋 Liste des utilisateurs dans Firestore:');
    const usersSnapshot = await db.collection('users').limit(10).get();
    usersSnapshot.docs.forEach(doc => {
      const data = doc.data();
      console.log(`  - ${data.email} (${doc.id}): ${data.role || 'user'}`);
    });
    
    console.log('\n🎉 Vérification terminée !');
    console.log('\n💡 Recommandation:');
    console.log('   Déconnectez-vous du navigateur et reconnectez-vous avec:');
    console.log('   - superadmin@fintrace.com / Admin123! (nouvel admin)');
    console.log('   - OU admin@fintrace.ci / FinTrace@SuperAdmin2026! (ancien admin)');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  } finally {
    process.exit(0);
  }
}

fixCurrentUser();
