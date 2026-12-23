const axios = require('axios');
const { getDb } = require('../config/firebase');

async function checkAdminCollections() {
  try {
    console.log('🔍 Vérification des collections d\'administrateurs...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Vérifier la collection admins
    console.log('2️⃣ Vérification de la collection "admins"...');
    
    try {
      const adminsResponse = await axios.get('http://localhost:3000/api/admin', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const admins = adminsResponse.data.data || [];
      console.log(`📊 Collection "admins": ${admins.length} administrateurs`);
      
    } catch (error) {
      console.log('❌ Erreur collection "admins":', error.message);
    }

    // 3. Vérifier la collection users avec filtre admin
    console.log('\n3️⃣ Vérification de la collection "users" avec filtre admin...');
    
    try {
      const usersResponse = await axios.get('http://localhost:3000/api/users', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const allUsers = usersResponse.data.data.users || [];
      const adminUsers = allUsers.filter(user => 
        user.isAdmin === true || 
        user.role === 'admin' || 
        user.role === 'super_admin' ||
        user.role === 'superadmin' ||
        user.segmentation?.segment === 'admin'
      );
      
      console.log(`📊 Collection "users": ${allUsers.length} utilisateurs au total`);
      console.log(`📊 Admins dans "users": ${adminUsers.length} administrateurs`);
      
      if (adminUsers.length > 0) {
        console.log('\n📋 Administrateurs trouvés:');
        adminUsers.forEach((admin, index) => {
          console.log(`   ${index + 1}. ${admin.email || admin.profile?.email || 'No email'}`);
          console.log(`      • ID: ${admin.uid}`);
          console.log(`      • Rôle: ${admin.role}`);
          console.log(`      • isAdmin: ${admin.isAdmin}`);
          console.log(`      • isActive: ${admin.isActive}`);
          console.log(`      • Segment: ${admin.segmentation?.segment}`);
        });
      }
      
    } catch (error) {
      console.log('❌ Erreur collection "users":', error.message);
    }

    // 4. Vérification directe Firestore
    console.log('\n4️⃣ Vérification directe Firestore...');
    
    try {
      const db = getDb();
      
      // Collection admins
      const adminsSnapshot = await db.collection('admins').get();
      console.log(`📊 Firestore collection "admins": ${adminsSnapshot.size} documents`);
      
      // Collection users
      const usersSnapshot = await db.collection('users').get();
      const adminDocs = usersSnapshot.docs.filter(doc => {
        const data = doc.data();
        return data.isAdmin === true || 
               data.role === 'admin' || 
               data.role === 'super_admin' ||
               data.role === 'superadmin' ||
               data.segmentation?.segment === 'admin';
      });
      
      console.log(`📊 Firestore collection "users": ${usersSnapshot.size} documents`);
      console.log(`📊 Admins dans Firestore "users": ${adminDocs.length} documents`);
      
      if (adminDocs.length > 0) {
        console.log('\n📋 Admins Firestore:');
        adminDocs.forEach((doc, index) => {
          const data = doc.data();
          console.log(`   ${index + 1}. ${data.email || data.profile?.email || 'No email'}`);
          console.log(`      • ID: ${doc.id}`);
          console.log(`      • Rôle: ${data.role}`);
          console.log(`      • isAdmin: ${data.isAdmin}`);
          console.log(`      • isActive: ${data.isActive}`);
        });
      }
      
    } catch (firestoreError) {
      console.log('❌ Erreur Firestore:', firestoreError.message);
    }

    // 5. Diagnostic
    console.log('\n5️⃣ Diagnostic:');
    console.log('   • Si la collection "admins" est vide mais "users" contient des admins:');
    console.log('     - Le frontend utilise usersApi.getAll() pour charger les admins');
    console.log('     - Les actions utilisent adminApi.update() pour la collection "admins"');
    console.log('     - INCOHÉRENCE: Les données ne sont pas synchronisées');
    console.log('\n   • Solution:');
    console.log('     - Soit utiliser la collection "users" pour tout');
    console.log('     - Soit utiliser la collection "admins" pour tout');
    console.log('     - Soit synchroniser les deux collections');

    console.log('\n🌐 Test frontend:');
    console.log('   • Page administrateurs: http://localhost:8080/admins');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Vérification terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

checkAdminCollections();
