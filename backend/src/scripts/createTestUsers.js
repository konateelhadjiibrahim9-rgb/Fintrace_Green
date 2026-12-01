const admin = require('firebase-admin');
const logger = require('../utils/logger');

// Initialiser Firebase Admin SDK
const serviceAccount = require('../../serviceAccountKey.json');

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: serviceAccount.project_id
  });
}

const db = admin.firestore();

// Données de test variées
const testUsers = [
  {
    profile: {
      firstName: 'Marie',
      lastName: 'Konan',
      email: 'marie.konan@example.com',
      phone: '+2250712345679'
    },
    segmentation: {
      segment: 'jeunes_pro',
      subSegment: 'freelance'
    },
    subscription: {
      plan: 'basic',
      status: 'active',
      startDate: new Date('2024-01-15'),
      price: 0
    },
    stats: {
      totalTransactions: 45,
      carbonFootprint: 12.3,
      esgScore: 65.2
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 50,
      esgNotifications: true
    },
    isActive: true,
    isPremium: false,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Yao',
      lastName: 'Bamba',
      email: 'yao.bamba@example.com',
      phone: '+2250723456780'
    },
    segmentation: {
      segment: 'entreprises',
      subSegment: 'sme'
    },
    subscription: {
      plan: 'premium',
      status: 'active',
      startDate: new Date('2023-11-20'),
      price: 5000
    },
    stats: {
      totalTransactions: 234,
      carbonFootprint: 89.7,
      esgScore: 78.9
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 100,
      esgNotifications: true
    },
    isActive: true,
    isPremium: true,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Aminata',
      lastName: 'Touré',
      email: 'aminata.toure@example.com',
      phone: '+2250734567891'
    },
    segmentation: {
      segment: 'particuliers',
      subSegment: 'senior'
    },
    subscription: {
      plan: 'basic',
      status: 'active',
      startDate: new Date('2024-02-10'),
      price: 0
    },
    stats: {
      totalTransactions: 12,
      carbonFootprint: 5.8,
      esgScore: 42.1
    },
    esgPreferences: {
      enableCarbonTracking: false,
      carbonGoal: 30,
      esgNotifications: false
    },
    isActive: true,
    isPremium: false,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Kouadio',
      lastName: 'Kouamé',
      email: 'kouadio.kouame@example.com',
      phone: '+2250745678902'
    },
    segmentation: {
      segment: 'jeunes_pro',
      subSegment: 'startup'
    },
    subscription: {
      plan: 'premium',
      status: 'trial',
      startDate: new Date('2024-03-01'),
      endDate: new Date('2024-03-15'),
      price: 0
    },
    stats: {
      totalTransactions: 8,
      carbonFootprint: 3.2,
      esgScore: 55.5
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 25,
      esgNotifications: true
    },
    isActive: true,
    isPremium: true,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Fatoumata',
      lastName: 'Diallo',
      email: 'fatoumata.diallo@example.com',
      phone: '+2250756789013'
    },
    segmentation: {
      segment: 'entreprises',
      subSegment: 'large_corp'
    },
    subscription: {
      plan: 'premium',
      status: 'active',
      startDate: new Date('2023-06-15'),
      price: 10000
    },
    stats: {
      totalTransactions: 567,
      carbonFootprint: 156.4,
      esgScore: 85.3
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 200,
      esgNotifications: true
    },
    isActive: true,
    isPremium: true,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Mohamed',
      lastName: 'Sylla',
      email: 'mohamed.sylla@example.com',
      phone: '+2250767890124'
    },
    segmentation: {
      segment: 'particuliers',
      subSegment: 'student'
    },
    subscription: {
      plan: 'basic',
      status: 'active',
      startDate: new Date('2024-03-05'),
      price: 0
    },
    stats: {
      totalTransactions: 3,
      carbonFootprint: 1.1,
      esgScore: 38.7
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 20,
      esgNotifications: false
    },
    isActive: true,
    isPremium: false,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Adama',
      lastName: 'Konaté',
      email: 'adama.konate@example.com',
      phone: '+2250778901235'
    },
    segmentation: {
      segment: 'jeunes_pro',
      subSegment: 'consultant'
    },
    subscription: {
      plan: 'basic',
      status: 'suspended',
      startDate: new Date('2023-12-01'),
      suspendedDate: new Date('2024-02-28'),
      price: 0
    },
    stats: {
      totalTransactions: 67,
      carbonFootprint: 23.4,
      esgScore: 59.8
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 40,
      esgNotifications: true
    },
    isActive: false,
    isPremium: false,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Brahima',
      lastName: 'Ouattara',
      email: 'brahima.ouattara@example.com',
      phone: '+2250789012346'
    },
    segmentation: {
      segment: 'entreprises',
      subSegment: 'startup'
    },
    subscription: {
      plan: 'premium',
      status: 'expired',
      startDate: new Date('2023-09-01'),
      endDate: new Date('2024-02-29'),
      price: 3000
    },
    stats: {
      totalTransactions: 189,
      carbonFootprint: 67.8,
      esgScore: 71.2
    },
    esgPreferences: {
      enableCarbonTracking: false,
      carbonGoal: 80,
      esgNotifications: true
    },
    isActive: true,
    isPremium: false,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Awa',
      lastName: 'Bamba',
      email: 'awa.bamba@example.com',
      phone: '+2250790123457'
    },
    segmentation: {
      segment: 'particuliers',
      subSegment: 'family'
    },
    subscription: {
      plan: 'premium',
      status: 'active',
      startDate: new Date('2024-01-20'),
      price: 2500
    },
    stats: {
      totalTransactions: 98,
      carbonFootprint: 34.5,
      esgScore: 68.9
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 60,
      esgNotifications: true
    },
    isActive: true,
    isPremium: true,
    isAdmin: false
  },
  {
    profile: {
      firstName: 'Sékou',
      lastName: 'Doumbia',
      email: 'sekou.doumbia@example.com',
      phone: '+2250701234568'
    },
    segmentation: {
      segment: 'jeunes_pro',
      subSegment: 'digital_nomad'
    },
    subscription: {
      plan: 'basic',
      status: 'active',
      startDate: new Date('2024-02-25'),
      price: 0
    },
    stats: {
      totalTransactions: 23,
      carbonFootprint: 8.9,
      esgScore: 51.3
    },
    esgPreferences: {
      enableCarbonTracking: true,
      carbonGoal: 35,
      esgNotifications: true
    },
    isActive: true,
    isPremium: false,
    isAdmin: false
  }
];

async function createTestUsers() {
  try {
    console.log('🔧 Création de 10 utilisateurs de test variés...\n');

    const db = admin.firestore();
    const auth = admin.auth();
    
    let createdCount = 0;
    let errorCount = 0;

    for (let i = 0; i < testUsers.length; i++) {
      const userData = testUsers[i];
      const uid = `test_user_${String(i + 4).padStart(3, '0')}`; // test_user_004 à test_user_013
      
      try {
        // Créer dans Firestore
        const userDoc = {
          uid,
          email: userData.profile.email,
          password: '$2a$12$LQv3c1yqBWVHxkd0L9vKOYj6QqfJ9d2zF7k8m5n6P9k1x2WfG', // Hash par défaut
          ...userData,
          createdAt: new Date(),
          updatedAt: new Date()
        };

        await db.collection('users').doc(uid).set(userDoc);
        
        // Créer dans Firebase Auth (optionnel - seulement si les permissions le permettent)
        try {
          await auth.createUser({
            uid,
            email: userData.profile.email,
            password: 'Test1234!',
            displayName: `${userData.profile.firstName} ${userData.profile.lastName}`
          });
        } catch (authError) {
          // Ignorer les erreurs Firebase Auth (permissions)
          console.log(`   ⚠️ Firebase Auth: ${authError.message.substring(0, 50)}...`);
        }

        console.log(`✅ ${i + 1}. ${userData.profile.firstName} ${userData.profile.lastName}`);
        console.log(`   Email: ${userData.profile.email}`);
        console.log(`   Segment: ${userData.segmentation.segment} / ${userData.segmentation.subSegment}`);
        console.log(`   Abonnement: ${userData.subscription.plan} (${userData.subscription.status})`);
        console.log(`   Statut: ${userData.isActive ? 'Actif' : 'Inactif'}`);
        console.log(`   Premium: ${userData.isPremium ? 'Oui' : 'Non'}`);
        console.log(`   ESG: ${userData.stats.esgScore}/100`);
        console.log(`   Transactions: ${userData.stats.totalTransactions}`);
        console.log(`   Carbone: ${userData.stats.carbonFootprint} kg CO2`);
        console.log('');

        createdCount++;

      } catch (error) {
        console.log(`❌ Erreur création utilisateur ${i + 1}: ${error.message}`);
        errorCount++;
      }
    }

    console.log(`🎉 Création terminée !`);
    console.log(`✅ Utilisateurs créés: ${createdCount}`);
    console.log(`❌ Erreurs: ${errorCount}`);
    console.log(`\n📊 Résumé des créations:`);
    console.log(`   • Total: ${createdCount} nouveaux utilisateurs`);
    console.log(`   • Actifs: ${testUsers.filter(u => u.isActive).length}`);
    console.log(`   • Premium: ${testUsers.filter(u => u.isPremium).length}`);
    console.log(`   • Basic: ${testUsers.filter(u => u.subscription.plan === 'basic').length}`);
    console.log(`   • Suspendus: ${testUsers.filter(u => !u.isActive).length}`);
    console.log(`   • Essai: ${testUsers.filter(u => u.subscription.status === 'trial').length}`);
    console.log(`   • Expirés: ${testUsers.filter(u => u.subscription.status === 'expired').length}`);
    console.log(`\n🌐 Accès admin panel:`);
    console.log(`   • URL: http://localhost:8080/users`);
    console.log(`   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)`);
    console.log(`\n🔑 Identifiants de test:`);
    console.log(`   • Email: marie.konan@example.com`);
    console.log(`   • Mot de passe: Test1234!`);
    console.log(`   (Valable pour tous les utilisateurs créés)`);

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

createTestUsers();
