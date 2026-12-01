const admin = require('firebase-admin');
const bcrypt = require('bcryptjs');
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

async function createLocalAdmin() {
  try {
    console.log('🔧 Création de l\'administrateur local...');
    
    const adminEmail = 'admin@fintrace.ci';
    const adminPassword = process.env.ADMIN_DEFAULT_PASSWORD;
    
    // Hasher le mot de passe
    const hashedPassword = await bcrypt.hash(adminPassword, 12);
    
    // Générer un UID admin
    const adminUid = 'admin_fintrace_001';
    
    // Créer le document admin directement dans Firestore
    const adminDoc = {
      email: adminEmail,
      password: hashedPassword,
      role: 'super_admin',
      permissions: ['read', 'write', 'delete', 'admin'],
      isActive: true,
      createdAt: new Date(),
      lastLogin: new Date(),
      profile: {
        firstName: 'FinTrace',
        lastName: 'Admin',
        email: adminEmail,
        phone: '+225000000000'
      },
      segmentation: {
        segment: 'admin',
        subSegment: 'super_admin'
      },
      subscription: {
        plan: 'admin',
        status: 'active',
        startDate: new Date(),
        price: 0
      },
      stats: {
        totalTransactions: 0,
        carbonFootprint: 0,
        esgScore: 100
      },
      esgPreferences: {
        enableCarbonTracking: true,
        carbonGoal: 0,
        esgNotifications: true
      },
      isActive: true,
      isPremium: true,
      isAdmin: true,
      createdAt: new Date(),
      updatedAt: new Date()
    };
    
    await db.collection('users').doc(adminUid).set(adminDoc);
    console.log('✅ Document admin créé dans Firestore');
    
    // Créer un document dans la collection admin
    const adminConfig = {
      email: adminEmail,
      password: hashedPassword,
      role: 'super_admin',
      permissions: ['read', 'write', 'delete', 'admin'],
      isActive: true,
      createdAt: new Date(),
      lastLogin: new Date()
    };
    
    await db.collection('admin_users').doc(adminUid).set(adminConfig);
    console.log('✅ Document admin_users créé');
    
    console.log('\n🎉 Administrateur local créé avec succès !');
    console.log('📧 Email:', adminEmail);
    console.log('🔑 Mot de passe:', adminPassword);
    console.log('🆔 UID:', adminUid);
    console.log('\n🌐 Vous pouvez maintenant vous connecter sur:');
    console.log('   - Frontend: http://localhost:3000');
    console.log('   - Admin Panel: http://localhost:3001');
    console.log('\n📝 Note: L\'authentification se fera via la base de données locale');
    
  } catch (error) {
    console.error('❌ Erreur lors de la création de l\'admin:', error);
  }
  
  process.exit(0);
}

// Exécuter si appelé directement
if (require.main === module) {
  createLocalAdmin();
}

module.exports = { createLocalAdmin };
