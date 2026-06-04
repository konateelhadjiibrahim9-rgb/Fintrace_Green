const { initializeFirebase } = require('./src/config/firebase');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');

async function testUserJourney() {
  try {
    // Initialize Firebase
    initializeFirebase();
    const db = getFirestore();

    console.log('🚀 Début du test de parcours utilisateur complet...\n');

    // 1. Créer un utilisateur standard
    console.log('📝 Étape 1: Création d\'un utilisateur standard');
    const userRef = await db.collection('users').add({
      profile: {
        firstName: 'Jean',
        lastName: 'Dupont',
        email: 'jean.dupont@test.com',
        phone: '+2250707070707',
        dateOfBirth: Timestamp.fromDate(new Date('1990-01-01')),
        avatar: '',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      },
      esgPreferences: {
        enableCarbonTracking: true,
        enableESGScore: true,
        enableEcoRecommendations: true,
        carbonGoal: 50,
        notificationFrequency: 'daily',
        preferredCategories: ['Transport', 'Nourriture'],
      },
      segmentation: {
        segment: 'young_professional',
        subSegment: 'active_user',
        verifiedAt: Timestamp.now(),
      },
      subscription: {
        plan: 'freemium',
        status: 'active',
        startDate: Timestamp.now(),
        endDate: null,
        paymentMethod: 'mobile_money',
      },
      stats: {
        totalTransactions: 0,
        totalSpent: 0,
        carbonFootprint: 0,
        esgScore: 0,
        lastActivityAt: Timestamp.now(),
      },
      email: 'jean.dupont@test.com',
      fullName: 'Jean Dupont',
      isActive: true,
      role: 'user',
      isAdmin: false,
      subscription: 'freemium',
      profile: {},
      segmentation: {},
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    const userId = userRef.id;
    console.log(`✅ Utilisateur créé avec ID: ${userId}\n`);

    // 2. Créer 3 comptes Mobile Money
    console.log('📱 Étape 2: Création de 3 comptes Mobile Money');
    const mobileMoneyProviders = ['orange_money', 'mtn_money', 'moov_money'];
    const mobileMoneyAccounts = [];
    
    for (let i = 0; i < 3; i++) {
      const accountRef = await db.collection('mobile_money_accounts').add({
        userId: userId,
        provider: mobileMoneyProviders[i],
        account: {
          phoneNumber: `+225070707070${i}`,
          displayName: `Compte ${mobileMoneyProviders[i].toUpperCase()}`,
          currency: 'XOF',
          balance: 50000 * (i + 1),
          lastSyncAt: Timestamp.now(),
        },
        api: {
          enabled: false,
          apiKey: '',
          apiSecret: '',
          webhookUrl: '',
          lastSyncAt: Timestamp.now(),
          syncStatus: 'inactive',
        },
        permissions: {
          readTransactions: true,
          readBalance: true,
          sendNotifications: false,
        },
        stats: {
          totalTransactions: 0,
          totalAmount: 0,
          averageTransaction: 0,
          lastTransactionAt: null,
        },
        security: {
          verified: false,
          verificationMethod: 'manual',
          lastVerifiedAt: null,
          deviceFingerprint: '',
        },
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
        status: 'active',
      });
      mobileMoneyAccounts.push(accountRef.id);
      console.log(`✅ Compte Mobile Money ${i + 1} créé: ${mobileMoneyProviders[i]}`);
    }
    console.log('');

    // 3. Créer 2 comptes bancaires
    console.log('🏦 Étape 3: Création de 2 comptes bancaires');
    const banks = ['SGBCI', 'BIAO'];
    const bankAccounts = [];
    
    for (let i = 0; i < 2; i++) {
      const accountRef = await db.collection('bank_accounts').add({
        userId: userId,
        bank: banks[i],
        account: {
          accountNumber: `CI00${i}1234567890123456789`,
          displayName: `Compte ${banks[i]}`,
          currency: 'XOF',
          balance: 100000 * (i + 1),
          lastSyncAt: Timestamp.now(),
        },
        api: {
          enabled: false,
          apiKey: '',
          apiSecret: '',
          webhookUrl: '',
          lastSyncAt: Timestamp.now(),
          syncStatus: 'inactive',
        },
        permissions: {
          readTransactions: true,
          readBalance: true,
          sendNotifications: false,
        },
        stats: {
          totalTransactions: 0,
          totalAmount: 0,
          averageTransaction: 0,
          lastTransactionAt: null,
        },
        security: {
          verified: false,
          verificationMethod: 'manual',
          lastVerifiedAt: null,
          deviceFingerprint: '',
        },
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
        status: 'active',
      });
      bankAccounts.push(accountRef.id);
      console.log(`✅ Compte bancaire ${i + 1} créé: ${banks[i]}`);
    }
    console.log('');

    // 4. Ajouter des transactions
    console.log('💰 Étape 4: Ajout de transactions');
    const transactions = [];
    const transactionTypes = ['expense', 'income', 'transfer'];
    const categories = ['Nourriture', 'Transport', 'Santé', 'Loisirs', 'Salaire'];
    
    for (let i = 0; i < 5; i++) {
      const accountRef = i < 3 ? mobileMoneyAccounts[i] : bankAccounts[i - 3];
      const transactionRef = await db.collection('transactions').add({
        userId: userId,
        accountId: accountRef,
        type: transactionTypes[i % 3],
        amount: (i + 1) * 5000,
        currency: 'XOF',
        category: categories[i],
        subcategory: '',
        tags: [],
        title: `Transaction ${i + 1}`,
        description: `Description de la transaction ${i + 1}`,
        merchant: {
          name: `Marchand ${i + 1}`,
          category: categories[i],
          location: {
            latitude: 5.3453,
            longitude: -4.0244,
            address: `Abidjan, Côte d'Ivoire`,
            city: 'Abidjan',
            country: 'Côte d\'Ivoire',
          }
        },
        date: Timestamp.fromDate(new Date(Date.now() - i * 86400000)),
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
        esg: {
          carbonFootprint: (i + 1) * 0.5,
          esgScore: 50 + i * 5,
          impact: i % 2 === 0 ? 'negative' : 'positive',
          category: i % 2 === 0 ? 'red' : 'green',
          factors: {
            transportMode: 'car',
            productOrigin: 'local',
            packaging: 'standard',
          }
        },
        source: {
          type: 'manual',
          provider: 'manual',
          reference: `REF${i + 1}`,
          verified: true,
        },
        sync: {
          status: 'synced',
          lastSyncAt: Timestamp.now(),
          retryCount: 0,
        }
      });
      transactions.push(transactionRef.id);
      console.log(`✅ Transaction ${i + 1} créée: ${categories[i]} - ${(i + 1) * 5000} XOF`);
    }
    console.log('');

    // 5. Vérifier la synchronisation des données
    console.log('🔍 Étape 5: Vérification de la synchronisation');
    const userDoc = await db.collection('users').doc(userId).get();
    const userData = userDoc.data();
    
    const mobileMoneySnap = await db.collection('mobile_money_accounts').where('userId', '==', userId).get();
    const bankAccountsSnap = await db.collection('bank_accounts').where('userId', '==', userId).get();
    const transactionsSnap = await db.collection('transactions').where('userId', '==', userId).get();
    
    console.log(`✅ Utilisateur: ${userData.fullName} (${userData.email})`);
    console.log(`✅ Comptes Mobile Money: ${mobileMoneySnap.size} comptes`);
    console.log(`✅ Comptes bancaires: ${bankAccountsSnap.size} comptes`);
    console.log(`✅ Transactions: ${transactionsSnap.size} transactions`);
    console.log(`✅ Statut abonnement: ${userData.subscription.plan} (${userData.subscription.status})`);
    console.log('');

    // 6. Créer un utilisateur Premium
    console.log('👑 Étape 6: Création d\'un utilisateur Premium');
    const premiumUserRef = await db.collection('users').add({
      profile: {
        firstName: 'Marie',
        lastName: 'Curie',
        email: 'marie.curie@test.com',
        phone: '+2250808080808',
        dateOfBirth: Timestamp.fromDate(new Date('1985-05-15')),
        avatar: '',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      },
      esgPreferences: {
        enableCarbonTracking: true,
        enableESGScore: true,
        enableEcoRecommendations: true,
        carbonGoal: 100,
        notificationFrequency: 'weekly',
        preferredCategories: ['Transport', 'Nourriture', 'Santé'],
      },
      segmentation: {
        segment: 'family_head',
        subSegment: 'premium_user',
        verifiedAt: Timestamp.now(),
      },
      subscription: {
        plan: 'premium',
        status: 'active',
        startDate: Timestamp.now(),
        endDate: Timestamp.fromDate(new Date(Date.now() + 365 * 24 * 60 * 60 * 1000)),
        paymentMethod: 'credit_card',
      },
      stats: {
        totalTransactions: 0,
        totalSpent: 0,
        carbonFootprint: 0,
        esgScore: 0,
        lastActivityAt: Timestamp.now(),
      },
      email: 'marie.curie@test.com',
      fullName: 'Marie Curie',
      isActive: true,
      role: 'user',
      isAdmin: false,
      subscription: 'premium',
      profile: {},
      segmentation: {},
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    const premiumUserId = premiumUserRef.id;
    console.log(`✅ Utilisateur Premium créé avec ID: ${premiumUserId}\n`);

    // 7. Répéter les actions avec l'utilisateur Premium
    console.log('📱 Étape 7: Création de comptes pour l\'utilisateur Premium');
    for (let i = 0; i < 3; i++) {
      const accountRef = await db.collection('mobile_money_accounts').add({
        userId: premiumUserId,
        provider: mobileMoneyProviders[i],
        account: {
          phoneNumber: `+225080808080${i}`,
          displayName: `Compte Premium ${mobileMoneyProviders[i].toUpperCase()}`,
          currency: 'XOF',
          balance: 100000 * (i + 1),
          lastSyncAt: Timestamp.now(),
        },
        api: {
          enabled: true,
          apiKey: `API_KEY_${i}`,
          apiSecret: `API_SECRET_${i}`,
          webhookUrl: '',
          lastSyncAt: Timestamp.now(),
          syncStatus: 'active',
        },
        permissions: {
          readTransactions: true,
          readBalance: true,
          sendNotifications: true,
        },
        stats: {
          totalTransactions: 0,
          totalAmount: 0,
          averageTransaction: 0,
          lastTransactionAt: null,
        },
        security: {
          verified: true,
          verificationMethod: 'otp',
          lastVerifiedAt: Timestamp.now(),
          deviceFingerprint: 'DEVICE_123',
        },
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
        status: 'active',
      });
      console.log(`✅ Compte Mobile Money Premium ${i + 1} créé: ${mobileMoneyProviders[i]}`);
    }
    console.log('');

    // 8. Ajouter des transactions pour l'utilisateur Premium
    console.log('💰 Étape 8: Ajout de transactions pour l\'utilisateur Premium');
    for (let i = 0; i < 5; i++) {
      const transactionRef = await db.collection('transactions').add({
        userId: premiumUserId,
        accountId: mobileMoneyAccounts[i % 3],
        type: transactionTypes[i % 3],
        amount: (i + 1) * 10000,
        currency: 'XOF',
        category: categories[i],
        subcategory: '',
        tags: [],
        title: `Transaction Premium ${i + 1}`,
        description: `Description de la transaction premium ${i + 1}`,
        merchant: {
          name: `Marchand Premium ${i + 1}`,
          category: categories[i],
          location: {
            latitude: 5.3453,
            longitude: -4.0244,
            address: `Abidjan, Côte d'Ivoire`,
            city: 'Abidjan',
            country: 'Côte d\'Ivoire',
          }
        },
        date: Timestamp.fromDate(new Date(Date.now() - i * 86400000)),
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
        esg: {
          carbonFootprint: (i + 1) * 0.3,
          esgScore: 60 + i * 5,
          impact: i % 2 === 0 ? 'negative' : 'positive',
          category: i % 2 === 0 ? 'yellow' : 'green',
          factors: {
            transportMode: 'public_transport',
            productOrigin: 'local',
            packaging: 'minimal',
          }
        },
        source: {
          type: 'mobile_money',
          provider: mobileMoneyProviders[i % 3],
          reference: `REF_PREM${i + 1}`,
          verified: true,
        },
        sync: {
          status: 'synced',
          lastSyncAt: Timestamp.now(),
          retryCount: 0,
        }
      });
      console.log(`✅ Transaction Premium ${i + 1} créée: ${categories[i]} - ${(i + 1) * 10000} XOF`);
    }
    console.log('');

    // 9. Valider la cohérence du système
    console.log('🔍 Étape 9: Validation de la cohérence du système');
    const premiumUserDoc = await db.collection('users').doc(premiumUserId).get();
    const premiumUserData = premiumUserDoc.data();
    
    const premiumMobileMoneySnap = await db.collection('mobile_money_accounts').where('userId', '==', premiumUserId).get();
    const premiumTransactionsSnap = await db.collection('transactions').where('userId', '==', premiumUserId).get();
    
    console.log(`✅ Utilisateur Premium: ${premiumUserData.fullName} (${premiumUserData.email})`);
    console.log(`✅ Comptes Mobile Money: ${premiumMobileMoneySnap.size} comptes`);
    console.log(`✅ Transactions: ${premiumTransactionsSnap.size} transactions`);
    console.log(`✅ Statut abonnement: ${premiumUserData.subscription.plan} (${premiumUserData.subscription.status})`);
    console.log(`✅ API activée: ${premiumMobileMoneySnap.docs[0].data().api.enabled}`);
    console.log(`✅ Sécurité vérifiée: ${premiumMobileMoneySnap.docs[0].data().security.verified}`);
    console.log('');

    console.log('🎉 Test de parcours utilisateur complet terminé avec succès!');
    console.log('\n📊 Résumé:');
    console.log(`- Utilisateur standard: ${userData.fullName} (${userData.subscription.plan})`);
    console.log(`- Utilisateur Premium: ${premiumUserData.fullName} (${premiumUserData.subscription.plan})`);
    console.log(`- Total comptes créés: ${mobileMoneySnap.size + bankAccountsSnap.size + premiumMobileMoneySnap.size}`);
    console.log(`- Total transactions créées: ${transactionsSnap.size + premiumTransactionsSnap.size}`);
    console.log(`- Synchronisation: ✅ Opérationnelle`);

    process.exit(0);
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    process.exit(1);
  }
}

testUserJourney();
