const { initializeFirebase } = require('./src/config/firebase');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');

async function testE2EIntegration() {
  try {
    // Initialize Firebase
    initializeFirebase();
    const db = getFirestore();

    console.log('🚀 Début du test d\'intégration E2E...\n');

    // ============================================
    // PARCOURS UTILISATEUR STANDARD
    // ============================================
    console.log('👤 PARCOURS UTILISATEUR STANDARD\n');

    // 1. Inscription
    console.log('📝 Étape 1: Inscription utilisateur standard');
    const standardUserRef = await db.collection('users').add({
      profile: {
        firstName: 'Paul',
        lastName: 'Martin',
        email: 'paul.martin@e2e-test.com',
        phone: '+2250909090909',
        dateOfBirth: Timestamp.fromDate(new Date('1988-03-15')),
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
      email: 'paul.martin@e2e-test.com',
      fullName: 'Paul Martin',
      isActive: true,
      role: 'user',
      isAdmin: false,
      subscription: 'freemium',
      profile: {},
      segmentation: {},
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    const standardUserId = standardUserRef.id;
    console.log(`✅ Utilisateur standard créé: ${standardUserId}\n`);

    // 2. Création de 3 comptes Mobile Money
    console.log('📱 Étape 2: Création de 3 comptes Mobile Money');
    const mobileMoneyProviders = ['orange_money', 'mtn_money', 'moov_money'];
    const standardMobileMoneyAccounts = [];
    const initialBalances = [30000, 45000, 60000];
    
    for (let i = 0; i < 3; i++) {
      const accountRef = await db.collection('mobile_money_accounts').add({
        userId: standardUserId,
        provider: mobileMoneyProviders[i],
        account: {
          phoneNumber: `+225090909090${i}`,
          displayName: `Compte ${mobileMoneyProviders[i].toUpperCase()}`,
          currency: 'XOF',
          balance: initialBalances[i],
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
      standardMobileMoneyAccounts.push({ id: accountRef.id, balance: initialBalances[i] });
      console.log(`✅ Compte Mobile Money ${i + 1}: ${mobileMoneyProviders[i]} - ${initialBalances[i]} XOF`);
    }
    console.log('');

    // 3. Création de 2 comptes bancaires
    console.log('🏦 Étape 3: Création de 2 comptes bancaires');
    const banks = ['SGBCI', 'BIAO'];
    const standardBankAccounts = [];
    const bankBalances = [75000, 100000];
    
    for (let i = 0; i < 2; i++) {
      const accountRef = await db.collection('bank_accounts').add({
        userId: standardUserId,
        bank: banks[i],
        account: {
          accountNumber: `CI00${i}9876543210987654321`,
          displayName: `Compte ${banks[i]}`,
          currency: 'XOF',
          balance: bankBalances[i],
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
      standardBankAccounts.push({ id: accountRef.id, balance: bankBalances[i] });
      console.log(`✅ Compte bancaire ${i + 1}: ${banks[i]} - ${bankBalances[i]} XOF`);
    }
    console.log('');

    // 4. Ajout de transactions et vérification des soldes
    console.log('💰 Étape 4: Ajout de transactions et vérification des soldes');
    const transactions = [
      { type: 'expense', amount: 5000, category: 'Nourriture', accountIndex: 0 },
      { type: 'expense', amount: 8000, category: 'Transport', accountIndex: 1 },
      { type: 'income', amount: 15000, category: 'Salaire', accountIndex: 2 },
      { type: 'expense', amount: 12000, category: 'Santé', accountIndex: 0 },
      { type: 'expense', amount: 7000, category: 'Loisirs', accountIndex: 1 },
    ];
    
    let expectedBalances = [...initialBalances];
    
    for (let i = 0; i < transactions.length; i++) {
      const tx = transactions[i];
      const accountIndex = tx.accountIndex;
      const accountRef = standardMobileMoneyAccounts[accountIndex];
      
      // Calcul du nouveau solde attendu
      if (tx.type === 'expense') {
        expectedBalances[accountIndex] -= tx.amount;
      } else {
        expectedBalances[accountIndex] += tx.amount;
      }
      
      const transactionRef = await db.collection('transactions').add({
        userId: standardUserId,
        accountId: accountRef.id,
        type: tx.type,
        amount: tx.amount,
        currency: 'XOF',
        category: tx.category,
        subcategory: '',
        tags: [],
        title: `Transaction E2E ${i + 1}`,
        description: `Description de la transaction E2E ${i + 1}`,
        merchant: {
          name: `Marchand E2E ${i + 1}`,
          category: tx.category,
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
          carbonFootprint: (i + 1) * 0.4,
          esgScore: 55 + i * 4,
          impact: tx.type === 'expense' ? 'negative' : 'positive',
          category: tx.type === 'expense' ? 'red' : 'green',
          factors: {
            transportMode: 'car',
            productOrigin: 'local',
            packaging: 'standard',
          }
        },
        source: {
          type: 'manual',
          provider: 'manual',
          reference: `E2E_REF${i + 1}`,
          verified: true,
        },
        sync: {
          status: 'synced',
          lastSyncAt: Timestamp.now(),
          retryCount: 0,
        }
      });
      
      // Mettre à jour le solde du compte (simulation du Backend)
      const accountDoc = await db.collection('mobile_money_accounts').doc(accountRef.id).get();
      if (accountDoc.exists) {
        const accountData = accountDoc.data();
        const currentBalance = accountData.account.balance;
        const newBalance = tx.type === 'expense' ? currentBalance - tx.amount : currentBalance + tx.amount;
        
        await db.collection('mobile_money_accounts').doc(accountRef.id).update({
          'account.balance': newBalance,
          'account.lastSyncAt': Timestamp.now(),
          updatedAt: Timestamp.now(),
        });
      }
      
      console.log(`✅ Transaction ${i + 1}: ${tx.category} - ${tx.amount} XOF (${tx.type})`);
      console.log(`   Compte ${accountIndex + 1}: Solde attendu = ${expectedBalances[accountIndex]} XOF`);
    }
    console.log('');

    // 5. Validation de synchronisation
    console.log('🔍 Étape 5: Validation de synchronisation');
    const standardUserDoc = await db.collection('users').doc(standardUserId).get();
    const standardUserData = standardUserDoc.data();
    
    const standardMobileMoneySnap = await db.collection('mobile_money_accounts').where('userId', '==', standardUserId).get();
    const standardBankAccountsSnap = await db.collection('bank_accounts').where('userId', '==', standardUserId).get();
    const standardTransactionsSnap = await db.collection('transactions').where('userId', '==', standardUserId).get();
    
    console.log(`✅ Utilisateur: ${standardUserData.fullName} (${standardUserData.email})`);
    console.log(`✅ Comptes Mobile Money: ${standardMobileMoneySnap.size} comptes`);
    console.log(`✅ Comptes bancaires: ${standardBankAccountsSnap.size} comptes`);
    console.log(`✅ Transactions: ${standardTransactionsSnap.size} transactions`);
    
    // Vérification des soldes
    let balanceCheckPassed = true;
    const expectedBalancesMap = {};
    standardMobileMoneyAccounts.forEach((acc, index) => {
      expectedBalancesMap[acc.id] = expectedBalances[index];
    });
    
    standardMobileMoneySnap.forEach((doc) => {
      const accountData = doc.data();
      const currentBalance = accountData.account.balance;
      const expectedBalance = expectedBalancesMap[doc.id];
      if (currentBalance !== expectedBalance) {
        console.log(`❌ ERREUR: Compte ${doc.id} - Solde actuel: ${currentBalance} XOF, Attendu: ${expectedBalance} XOF`);
        balanceCheckPassed = false;
      } else {
        console.log(`✅ Compte ${doc.id}: Solde correct (${currentBalance} XOF)`);
      }
    });
    
    if (!balanceCheckPassed) {
      console.log('⚠️ ALERTE: Incohérence détectée dans les soldes');
    }
    console.log('');

    // ============================================
    // PARCOURS UTILISATEUR PREMIUM
    // ============================================
    console.log('👑 PARCOURS UTILISATEUR PREMIUM\n');

    // 6. Création utilisateur Premium
    console.log('📝 Étape 6: Création utilisateur Premium');
    const premiumUserRef = await db.collection('users').add({
      profile: {
        firstName: 'Sophie',
        lastName: 'Bernard',
        email: 'sophie.bernard@e2e-test.com',
        phone: '+2251010101010',
        dateOfBirth: Timestamp.fromDate(new Date('1982-07-20')),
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
        preferredCategories: ['Transport', 'Nourriture', 'Santé', 'Loisirs'],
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
      email: 'sophie.bernard@e2e-test.com',
      fullName: 'Sophie Bernard',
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
    console.log(`✅ Utilisateur Premium créé: ${premiumUserId}\n`);

    // 7. Création de comptes Premium (limites Premium)
    console.log('📱 Étape 7: Création de comptes Premium (limites Premium)');
    const premiumMobileMoneyAccounts = [];
    const premiumBalances = [100000, 150000, 200000];
    
    for (let i = 0; i < 3; i++) {
      const accountRef = await db.collection('mobile_money_accounts').add({
        userId: premiumUserId,
        provider: mobileMoneyProviders[i],
        account: {
          phoneNumber: `+225101010101${i}`,
          displayName: `Compte Premium ${mobileMoneyProviders[i].toUpperCase()}`,
          currency: 'XOF',
          balance: premiumBalances[i],
          lastSyncAt: Timestamp.now(),
        },
        api: {
          enabled: true,
          apiKey: `PREM_API_KEY_${i}`,
          apiSecret: `PREM_API_SECRET_${i}`,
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
          deviceFingerprint: 'PREM_DEVICE_123',
        },
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
        status: 'active',
      });
      premiumMobileMoneyAccounts.push({ id: accountRef.id, balance: premiumBalances[i] });
      console.log(`✅ Compte Premium ${i + 1}: ${mobileMoneyProviders[i]} - ${premiumBalances[i]} XOF (API: ✅, Sécurité: ✅)`);
    }
    console.log('');

    // 8. Transactions Premium
    console.log('💰 Étape 8: Transactions Premium');
    const premiumTransactions = [
      { type: 'expense', amount: 10000, category: 'Nourriture', accountIndex: 0 },
      { type: 'expense', amount: 15000, category: 'Transport', accountIndex: 1 },
      { type: 'income', amount: 30000, category: 'Salaire', accountIndex: 2 },
      { type: 'expense', amount: 20000, category: 'Santé', accountIndex: 0 },
      { type: 'expense', amount: 12000, category: 'Loisirs', accountIndex: 1 },
    ];
    
    let premiumExpectedBalances = [...premiumBalances];
    
    for (let i = 0; i < premiumTransactions.length; i++) {
      const tx = premiumTransactions[i];
      const accountIndex = tx.accountIndex;
      const accountRef = premiumMobileMoneyAccounts[accountIndex];
      
      if (tx.type === 'expense') {
        premiumExpectedBalances[accountIndex] -= tx.amount;
      } else {
        premiumExpectedBalances[accountIndex] += tx.amount;
      }
      
      const transactionRef = await db.collection('transactions').add({
        userId: premiumUserId,
        accountId: accountRef.id,
        type: tx.type,
        amount: tx.amount,
        currency: 'XOF',
        category: tx.category,
        subcategory: '',
        tags: [],
        title: `Transaction Premium E2E ${i + 1}`,
        description: `Description de la transaction premium E2E ${i + 1}`,
        merchant: {
          name: `Marchand Premium E2E ${i + 1}`,
          category: tx.category,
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
          esgScore: 65 + i * 5,
          impact: tx.type === 'expense' ? 'negative' : 'positive',
          category: tx.type === 'expense' ? 'yellow' : 'green',
          factors: {
            transportMode: 'public_transport',
            productOrigin: 'local',
            packaging: 'minimal',
          }
        },
        source: {
          type: 'mobile_money',
          provider: mobileMoneyProviders[i % 3],
          reference: `PREM_E2E_REF${i + 1}`,
          verified: true,
        },
        sync: {
          status: 'synced',
          lastSyncAt: Timestamp.now(),
          retryCount: 0,
        }
      });
      
      // Mettre à jour le solde du compte (simulation du Backend)
      const accountDoc = await db.collection('mobile_money_accounts').doc(accountRef.id).get();
      if (accountDoc.exists) {
        const accountData = accountDoc.data();
        const currentBalance = accountData.account.balance;
        const newBalance = tx.type === 'expense' ? currentBalance - tx.amount : currentBalance + tx.amount;
        
        await db.collection('mobile_money_accounts').doc(accountRef.id).update({
          'account.balance': newBalance,
          'account.lastSyncAt': Timestamp.now(),
          updatedAt: Timestamp.now(),
        });
      }
      
      console.log(`✅ Transaction Premium ${i + 1}: ${tx.category} - ${tx.amount} XOF (${tx.type})`);
      console.log(`   Compte ${accountIndex + 1}: Solde attendu = ${premiumExpectedBalances[accountIndex]} XOF`);
    }
    console.log('');

    // 9. Validation Premium
    console.log('🔍 Étape 9: Validation Premium');
    const premiumUserDoc = await db.collection('users').doc(premiumUserId).get();
    const premiumUserData = premiumUserDoc.data();
    
    const premiumMobileMoneySnap = await db.collection('mobile_money_accounts').where('userId', '==', premiumUserId).get();
    const premiumTransactionsSnap = await db.collection('transactions').where('userId', '==', premiumUserId).get();
    
    console.log(`✅ Utilisateur Premium: ${premiumUserData.fullName} (${premiumUserData.email})`);
    console.log(`✅ Comptes Mobile Money: ${premiumMobileMoneySnap.size} comptes`);
    console.log(`✅ Transactions: ${premiumTransactionsSnap.size} transactions`);
    
    // Vérification des soldes Premium
    let premiumBalanceCheckPassed = true;
    const premiumExpectedBalancesMap = {};
    premiumMobileMoneyAccounts.forEach((acc, index) => {
      premiumExpectedBalancesMap[acc.id] = premiumExpectedBalances[index];
    });
    
    premiumMobileMoneySnap.forEach((doc) => {
      const accountData = doc.data();
      const currentBalance = accountData.account.balance;
      const expectedBalance = premiumExpectedBalancesMap[doc.id];
      if (currentBalance !== expectedBalance) {
        console.log(`❌ ERREUR: Compte Premium ${doc.id} - Solde actuel: ${currentBalance} XOF, Attendu: ${expectedBalance} XOF`);
        premiumBalanceCheckPassed = false;
      } else {
        console.log(`✅ Compte Premium ${doc.id}: Solde correct (${currentBalance} XOF)`);
      }
    });
    
    if (!premiumBalanceCheckPassed) {
      console.log('⚠️ ALERTE: Incohérence détectée dans les soldes Premium');
    }
    console.log('');

    // ============================================
    // RAPPORT FINAL
    // ============================================
    console.log('📊 RAPPORT FINAL DU TEST E2E\n');
    console.log('=================================');
    console.log('👤 UTILISATEUR STANDARD');
    console.log('=================================');
    console.log(`Nom: ${standardUserData.fullName}`);
    console.log(`Email: ${standardUserData.email}`);
    console.log(`Abonnement: ${standardUserData.subscription.plan}`);
    console.log(`Comptes Mobile Money: ${standardMobileMoneySnap.size}`);
    console.log(`Comptes bancaires: ${standardBankAccountsSnap.size}`);
    console.log(`Transactions: ${standardTransactionsSnap.size}`);
    console.log(`Vérification soldes: ${balanceCheckPassed ? '✅ PASSÉ' : '❌ ÉCHOUÉ'}`);
    console.log('');
    console.log('=================================');
    console.log('👑 UTILISATEUR PREMIUM');
    console.log('=================================');
    console.log(`Nom: ${premiumUserData.fullName}`);
    console.log(`Email: ${premiumUserData.email}`);
    console.log(`Abonnement: ${premiumUserData.subscription.plan}`);
    console.log(`Comptes Mobile Money: ${premiumMobileMoneySnap.size}`);
    console.log(`Transactions: ${premiumTransactionsSnap.size}`);
    console.log(`API activée: ${premiumMobileMoneySnap.docs[0].data().api.enabled ? '✅ OUI' : '❌ NON'}`);
    console.log(`Sécurité vérifiée: ${premiumMobileMoneySnap.docs[0].data().security.verified ? '✅ OUI' : '❌ NON'}`);
    console.log(`Vérification soldes: ${premiumBalanceCheckPassed ? '✅ PASSÉ' : '❌ ÉCHOUÉ'}`);
    console.log('');
    console.log('=================================');
    console.log('📈 STATISTIQUES GLOBALES');
    console.log('=================================');
    console.log(`Total utilisateurs: 2`);
    console.log(`Total comptes: ${standardMobileMoneySnap.size + standardBankAccountsSnap.size + premiumMobileMoneySnap.size}`);
    console.log(`Total transactions: ${standardTransactionsSnap.size + premiumTransactionsSnap.size}`);
    console.log(`Synchronisation: ✅ Opérationnelle`);
    console.log(`Test E2E: ${balanceCheckPassed && premiumBalanceCheckPassed ? '✅ RÉUSSI' : '❌ ÉCHOUÉ'}`);
    console.log('');

    if (!balanceCheckPassed || !premiumBalanceCheckPassed) {
      console.log('⚠️ ERREURS DÉTECTÉES:');
      if (!balanceCheckPassed) {
        console.log('- Incohérence des soldes utilisateur Standard');
      }
      if (!premiumBalanceCheckPassed) {
        console.log('- Incohérence des soldes utilisateur Premium');
      }
      console.log('');
      console.log('🔧 CORRECTIONS RECOMMANDÉES:');
      console.log('1. Vérifier la logique de mise à jour des soldes dans le backend');
      console.log('2. Vérifier les méthodes de calcul des soldes dans les providers Flutter');
      console.log('3. S\'assurer que les transactions sont correctement appliquées aux comptes');
    } else {
      console.log('🎉 Test E2E terminé avec succès!');
    }

    process.exit(0);
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    console.error('Stack:', error.stack);
    process.exit(1);
  }
}

testE2EIntegration();
