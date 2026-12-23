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

async function createAdminUser() {
  try {
    console.log('🔧 Création de l\'administrateur par défaut...');
    
    const adminEmail = 'admin@fintrace.ci';
    const adminPassword = process.env.ADMIN_DEFAULT_PASSWORD;
    
    // Hasher le mot de passe
    const hashedPassword = await bcrypt.hash(adminPassword, 12);
    
    // Créer l'utilisateur dans Firebase Auth
    const userRecord = await admin.auth().createUser({
      email: adminEmail,
      password: adminPassword,
      displayName: 'FinTrace Admin',
      emailVerified: true
    });
    
    console.log(`✅ Utilisateur Firebase créé: ${userRecord.uid}`);
    
    // Ajouter les claims admin
    await admin.auth().setCustomUserClaims(userRecord.uid, {
      admin: true,
      role: 'super_admin'
    });
    
    console.log('✅ Claims admin ajoutés');
    
    // Créer le document utilisateur dans Firestore
    const userDoc = {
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
    
    await db.collection('users').doc(userRecord.uid).set(userDoc);
    console.log('✅ Document utilisateur créé dans Firestore');
    
    // Créer un document admin séparé pour la configuration
    const adminConfig = {
      email: adminEmail,
      password: hashedPassword, // Note: en production, ne jamais stocker le mot de passe
      role: 'super_admin',
      permissions: ['read', 'write', 'delete', 'admin'],
      createdAt: new Date(),
      lastLogin: new Date(),
      isActive: true
    };
    
    await db.collection('admin_users').doc(userRecord.uid).set(adminConfig);
    console.log('✅ Document admin créé');
    
    console.log('\n🎉 Administrateur créé avec succès !');
    console.log('📧 Email:', adminEmail);
    console.log('🔑 Mot de passe:', adminPassword);
    console.log('🆔 UID:', userRecord.uid);
    console.log('\n🌐 Vous pouvez maintenant vous connecter sur:');
    console.log('   - Frontend: http://localhost:3000');
    console.log('   - Admin Panel: http://localhost:3001');
    
  } catch (error) {
    if (error.code === 'auth/email-already-exists') {
      console.log('ℹ️ L\'administrateur existe déjà');
      
      // Vérifier si l'utilisateur a les claims admin
      const userRecord = await admin.auth().getUserByEmail(adminEmail);
      const customClaims = userRecord.customClaims || {};
      
      if (!customClaims.admin) {
        await admin.auth().setCustomUserClaims(userRecord.uid, {
          admin: true,
          role: 'super_admin'
        });
        console.log('✅ Claims admin ajoutés à l\'utilisateur existant');
      } else {
        console.log('✅ L\'administrateur a déjà les claims admin');
      }
      
      // Vérifier le document dans Firestore
      const userDoc = await db.collection('users').doc(userRecord.uid).get();
      if (!userDoc.exists) {
        console.log('📝 Création du document utilisateur dans Firestore...');
        const userDocData = {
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
        
        await db.collection('users').doc(userRecord.uid).set(userDocData);
        console.log('✅ Document utilisateur créé dans Firestore');
      }
      
    } else {
      console.error('❌ Erreur lors de la création de l\'admin:', error);
    }
  }
  
  process.exit(0);
}

// Exécuter si appelé directement
if (require.main === module) {
  createAdminUser();
}

module.exports = { createAdminUser };
