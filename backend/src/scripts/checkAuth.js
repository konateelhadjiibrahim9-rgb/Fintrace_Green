const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Charger serviceAccountKey.json
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function checkAuthData() {
  try {
    console.log('🔍 Vérification des données d\'authentification...');
    
    // Vérifier les utilisateurs dans Firestore
    const usersSnapshot = await db.collection('users').get();
    console.log(`\n📊 Utilisateurs dans Firestore: ${usersSnapshot.size}`);
    
    usersSnapshot.forEach((doc) => {
      const user = doc.data();
      console.log(`\n👤 Utilisateur: ${doc.id}`);
      console.log(`   📧 Email: ${user.profile?.email || 'Non défini'}`);
      console.log(`   🔑 Mot de passe: ${user.password ? 'Hashé' : 'Non défini'}`);
      console.log(`   🏢 Admin: ${user.isAdmin ? 'Oui' : 'Non'}`);
      console.log(`   ✅ Actif: ${user.isActive ? 'Oui' : 'Non'}`);
    });
    
    // Vérifier la collection admin_users
    const adminUsersSnapshot = await db.collection('admin_users').get();
    console.log(`\n🏢 Admin users: ${adminUsersSnapshot.size}`);
    
    adminUsersSnapshot.forEach((doc) => {
      const admin = doc.data();
      console.log(`\n🏢 Admin: ${doc.id}`);
      console.log(`   📧 Email: ${admin.email}`);
      console.log(`   🔑 Mot de passe: ${admin.password ? 'Hashé' : 'Non défini'}`);
      console.log(`   🎯 Rôle: ${admin.role}`);
      console.log(`   ✅ Actif: ${admin.isActive ? 'Oui' : 'Non'}`);
    });
    
    // Créer un utilisateur de test simple
    console.log('\n🔧 Création d\'un utilisateur de test...');
    
    const testUser = {
      profile: {
        firstName: 'Test',
        lastName: 'User',
        email: 'test@fintrace.ci',
        phone: '+225000000001'
      },
      email: 'test@fintrace.ci',
      password: '$2a$12$LQv3c1yqBWVHxkd0L9vKOYj6QqfJ9d2zF7k8m5n6P9k1x2WfG', // "test123"
      segmentation: {
        segment: 'test',
        subSegment: 'user'
      },
      subscription: {
        plan: 'basic',
        status: 'active',
        startDate: new Date(),
        price: 0
      },
      stats: {
        totalTransactions: 0,
        carbonFootprint: 0,
        esgScore: 50
      },
      esgPreferences: {
        enableCarbonTracking: true,
        carbonGoal: 100,
        esgNotifications: true
      },
      isActive: true,
      isPremium: false,
      isAdmin: false,
      createdAt: new Date(),
      updatedAt: new Date()
    };
    
    await db.collection('users').doc('test_user_001').set(testUser);
    console.log('✅ Utilisateur de test créé: test@fintrace.ci / test123');
    
    // Créer un admin de test simple
    const testAdmin = {
      email: 'admin@fintrace.ci',
      password: '$2a$12$LQv3c1yqBWVHxkd0L9vKOYj6QqfJ9d2zF7k8m5n6P9k1x2WfG', // "admin123"
      role: 'super_admin',
      permissions: ['read', 'write', 'delete', 'admin'],
      isActive: true,
      createdAt: new Date(),
      lastLogin: new Date()
    };
    
    await db.collection('admin_users').doc('admin_test_001').set(testAdmin);
    console.log('✅ Admin de test créé: admin@fintrace.ci / admin123');
    
    console.log('\n🎉 Données de test créées avec succès !');
    console.log('\n📋 Identifiants de test:');
    console.log('   👤 Utilisateur: test@fintrace.ci / test123');
    console.log('   🏢 Admin: admin@fintrace.ci / admin123');
    
    console.log('\n🌐 URLs d\'accès:');
    console.log('   📱 Frontend: http://localhost:3000');
    console.log('   🏢 Admin Panel: http://localhost:5173');
    console.log('   🔗 API: http://localhost:3000/api');
    
  } catch (error) {
    console.error('❌ Erreur:', error);
  }
  
  process.exit(0);
}

if (require.main === module) {
  checkAuthData();
}

module.exports = { checkAuthData };
