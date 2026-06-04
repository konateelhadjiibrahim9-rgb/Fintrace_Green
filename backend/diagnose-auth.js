/**
 * Script pour diagnostiquer le problème d'authentification
 */
const admin = require('firebase-admin');

// Initialiser Firebase Admin
const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function diagnoseAuth() {
  try {
    console.log('🔍 Diagnostic authentification...\n');
    
    // Vérifier l'utilisateur admin@fintrace.ci dans Auth
    const adminAuth = await admin.auth().getUserByEmail('admin@fintrace.ci');
    console.log('👤 Utilisateur dans Firebase Auth:');
    console.log(`  UID: ${adminAuth.uid}`);
    console.log(`  Email: ${adminAuth.email}`);
    console.log(`  DisplayName: ${adminAuth.displayName || 'Non défini'}`);
    
    // Vérifier dans Firestore avec ce même UID
    const userDoc = await db.collection('users').doc(adminAuth.uid).get();
    console.log(`\n📄 Document Firestore avec UID ${adminAuth.uid}:`);
    console.log(`  Existe: ${userDoc.exists ? '✅ OUI' : '❌ NON'}`);
    
    if (userDoc.exists) {
      console.log(`  Données:`, JSON.stringify(userDoc.data(), null, 2));
    } else {
      console.log('  ⚠️ Le document n\'existe pas !');
      
      // Chercher par email
      console.log('\n🔎 Recherche par email dans Firestore...');
      const snapshot = await db.collection('users')
        .where('email', '==', 'admin@fintrace.ci')
        .limit(1)
        .get();
      
      if (!snapshot.empty) {
        const doc = snapshot.docs[0];
        console.log(`  Document trouvé avec ID: ${doc.id}`);
        console.log(`  Données:`, JSON.stringify(doc.data(), null, 2));
        console.log(`\n  ⚠️ PROBLÈME IDENTIFIÉ:`);
        console.log(`     L'UID dans Auth (${adminAuth.uid}) ≠ ID du document Firestore (${doc.id})`);
        console.log(`\n  🛠️ SOLUTION: Créer le document avec le bon UID ou mettre à jour`);
      } else {
        console.log('  ❌ Aucun document trouvé avec cet email');
      }
    }
    
    // Vérifier aussi l'autre admin
    console.log('\n\n👤 Vérification superadmin@fintrace.com:');
    try {
      const superAuth = await admin.auth().getUserByEmail('superadmin@fintrace.com');
      console.log(`  UID: ${superAuth.uid}`);
      
      const superDoc = await db.collection('users').doc(superAuth.uid).get();
      console.log(`  Document Firestore: ${superDoc.exists ? '✅ Existe' : '❌ Manquant'}`);
    } catch (e) {
      console.log(`  ❌ ${e.message}`);
    }
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  } finally {
    process.exit(0);
  }
}

diagnoseAuth();
