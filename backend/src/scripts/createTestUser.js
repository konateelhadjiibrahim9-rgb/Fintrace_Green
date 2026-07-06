const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Charger serviceAccountKey.json
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintrace-green-pro'
});

const db = admin.firestore();

async function createTestUser() {
  try {
    console.log('🔧 Création de l\'utilisateur de test...');
    
    const userId = 'NhU40fEHfVVJ9xGL4fmQuyP3ii23';
    const userEmail = 'test@fintrace.ci';
    const userPassword = 'TestUser2026!';
    
    // Créer l'utilisateur dans Firebase Auth avec l'UID spécifique
    const userRecord = await admin.auth().createUser({
      uid: userId,
      email: userEmail,
      password: userPassword,
      displayName: 'FinTrace Test User',
      emailVerified: true
    });
    
    console.log(`✅ Utilisateur Firebase créé: ${userRecord.uid}`);
    
    // Créer le document utilisateur dans Firestore
    const userDoc = {
      profile: {
        firstName: 'FinTrace',
        lastName: 'Test User',
        email: userEmail,
        phone: '+225000000000'
      },
      segmentation: {
        segment: 'user',
        subSegment: 'standard'
      },
      subscription: {
        plan: 'free',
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
      isPremium: false,
      isAdmin: false,
      role: 'user',
      createdAt: new Date(),
      updatedAt: new Date()
    };
    
    await db.collection('users').doc(userId).set(userDoc);
    console.log('✅ Document utilisateur créé dans Firestore');
    
    console.log('\n🎉 Utilisateur de test créé avec succès !');
    console.log('📧 Email:', userEmail);
    console.log('🔑 Mot de passe:', userPassword);
    console.log('🆔 UID:', userId);
    
  } catch (error) {
    if (error.code === 'auth/uid-already-exists') {
      console.log('ℹ️ L\'utilisateur existe déjà avec cet UID');
      
      // Récupérer l'utilisateur existant
      const userRecord = await admin.auth().getUser(userId);
      console.log('✅ Utilisateur existant:', userRecord.email);
      
      // Vérifier le document dans Firestore
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        console.log('📝 Création du document utilisateur dans Firestore...');
        const userDocData = {
          profile: {
            firstName: 'FinTrace',
            lastName: 'Test User',
            email: userRecord.email,
            phone: '+225000000000'
          },
          segmentation: {
            segment: 'user',
            subSegment: 'standard'
          },
          subscription: {
            plan: 'free',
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
          isPremium: false,
          isAdmin: false,
          role: 'user',
          createdAt: new Date(),
          updatedAt: new Date()
        };
        
        await db.collection('users').doc(userId).set(userDocData);
        console.log('✅ Document utilisateur créé dans Firestore');
      } else {
        console.log('✅ Le document utilisateur existe déjà dans Firestore');
      }
      
    } else {
      console.error('❌ Erreur lors de la création de l\'utilisateur:', error);
    }
  }
  
  process.exit(0);
}

// Exécuter si appelé directement
if (require.main === module) {
  createTestUser();
}

module.exports = { createTestUser };
