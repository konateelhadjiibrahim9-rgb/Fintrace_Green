const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');
const bcrypt = require('bcryptjs');

// Charger serviceAccountKey.json
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function debugAuth() {
  console.log('🔍 Debug Authentification Admin');
  console.log('================================\n');
  
  // 1. Vérifier l'admin dans admin_users
  console.log('📋 Collection admin_users:');
  const adminUsersSnapshot = await db.collection('admin_users').get();
  console.log(`   Nombre de documents: ${adminUsersSnapshot.size}`);
  
  adminUsersSnapshot.forEach((doc) => {
    const data = doc.data();
    console.log(`   - ${doc.id}: ${data.email} (${data.isActive ? 'actif' : 'inactif'})`);
  });
  
  // 2. Vérifier l'admin dans users
  console.log('\n📋 Collection users (isAdmin=true):');
  const usersSnapshot = await db.collection('users')
    .where('isAdmin', '==', true)
    .get();
  console.log(`   Nombre d'admins: ${usersSnapshot.size}`);
  
  usersSnapshot.forEach((doc) => {
    const data = doc.data();
    console.log(`   - ${doc.id}: ${data.profile?.email || data.email} (${data.isActive ? 'actif' : 'inactif'})`);
  });
  
  // 3. Test de mot de passe
  if (adminUsersSnapshot.size > 0) {
    const adminDoc = adminUsersSnapshot.docs[0];
    const adminData = adminDoc.data();
    
    console.log('\n🔐 Test mot de passe:');
    console.log(`   Email: ${adminData.email}`);
    console.log(`   Hash: ${adminData.password.substring(0, 20)}...`);
    
    const testPasswords = ['admin123', process.env.ADMIN_DEFAULT_PASSWORD];
    for (const pwd of testPasswords) {
      const isValid = await bcrypt.compare(pwd, adminData.password);
      console.log(`   "${pwd}": ${isValid ? '✅ VALIDE' : '❌ INVALIDE'}`);
    }
  }
  
  // 4. Simulation de la recherche du service auth
  console.log('\n🔍 Simulation recherche auth.service.js:');
  
  // Recherche dans admin_users
  const adminQuery = await db.collection('admin_users')
    .where('email', '==', 'admin@fintrace.ci')
    .where('isActive', '==', true)
    .limit(1)
    .get();
  
  console.log(`   Recherche admin_users: ${adminQuery.empty ? '❌ Vide' : '✅ Trouvé'}`);
  
  if (adminQuery.empty) {
    // Recherche dans users
    const userQuery = await db.collection('users')
      .where('profile.email', '==', 'admin@fintrace.ci')
      .where('isAdmin', '==', true)
      .where('isActive', '==', true)
      .limit(1)
      .get();
    
    console.log(`   Recherche users: ${userQuery.empty ? '❌ Vide' : '✅ Trouvé'}`);
    
    if (!userQuery.empty) {
      const userData = userQuery.docs[0].data();
      console.log(`   Utilisateur trouvé: ${userData.profile?.email || userData.email}`);
      console.log(`   Mot de passe présent: ${userData.password ? '✅' : '❌'}`);
    }
  } else {
    const adminData = adminQuery.docs[0].data();
    console.log(`   Admin trouvé: ${adminData.email}`);
    console.log(`   Mot de passe présent: ${adminData.password ? '✅' : '❌'}`);
  }
  
  console.log('\n🎯 Recommandations:');
  if (adminUsersSnapshot.size === 0 && usersSnapshot.size === 0) {
    console.log('   ❌ Aucun admin trouvé - Créer un admin');
  } else if (adminQuery.empty && usersSnapshot.empty) {
    console.log('   ❌ Admin non trouvé avec les critères - Vérifier les champs');
  } else {
    console.log('   ✅ Admin trouvé - Vérifier le mot de passe');
  }
  
  process.exit(0);
}

debugAuth().catch(console.error);
