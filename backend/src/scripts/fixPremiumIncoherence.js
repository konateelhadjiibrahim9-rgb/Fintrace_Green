const admin = require('firebase-admin');

// Initialiser Firebase Admin SDK
const serviceAccount = require('../../serviceAccountKey.json');

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: serviceAccount.project_id
  });
}

const db = admin.firestore();

async function fixPremiumIncoherence() {
  try {
    console.log('🔧 Correction des incohérences Premium...\n');

    // 1. Corriger Kouadio Kouamé (test_user_007)
    console.log('1️⃣ Correction de Kouadio Kouamé...');
    
    const kouadioDoc = await db.collection('users').doc('test_user_007').get();
    
    if (kouadioDoc.exists) {
      const kouadioData = kouadioDoc.data();
      
      console.log('   Données actuelles:');
      console.log(`   • isPremium: ${kouadioData.isPremium}`);
      console.log(`   • Subscription: ${kouadioData.subscription?.plan} (${kouadioData.subscription?.status})`);
      
      // Corriger le flag isPremium à false (car c'est un essai)
      await db.collection('users').doc('test_user_007').update({
        isPremium: false,
        updatedAt: new Date()
      });
      
      console.log('   ✅ Flag isPremium corrigé à false');
      console.log('   ✅ Utilisateur mis à jour');
    } else {
      console.log('   ❌ Utilisateur Kouadio Kouamé non trouvé');
    }

    // 2. Vérifier les autres utilisateurs pour s'assurer de la cohérence
    console.log('\n2️⃣ Vérification de la cohérence globale...');
    
    const usersSnapshot = await db.collection('users').get();
    const allUsers = usersSnapshot.docs.map(doc => ({ uid: doc.id, ...doc.data() }));
    
    // Filtrer les utilisateurs standards
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );

    let correctionsCount = 0;
    
    for (const user of standardUsers) {
      const isPremiumFlag = user.isPremium === true;
      const isActiveSubscription = user.subscription?.plan === 'premium' && user.subscription?.status === 'active';
      
      if (isPremiumFlag !== isActiveSubscription) {
        console.log(`\n   ⚠️  Incohérence détectée pour ${user.profile?.firstName} ${user.profile?.lastName}:`);
        console.log(`      UID: ${user.uid}`);
        console.log(`      isPremium: ${isPremiumFlag}`);
        console.log(`      Subscription: ${user.subscription?.plan} (${user.subscription?.status})`);
        console.log(`      Correction: isPremium -> ${isActiveSubscription}`);
        
        // Corriger automatiquement
        await db.collection('users').doc(user.uid).update({
          isPremium: isActiveSubscription,
          updatedAt: new Date()
        });
        
        correctionsCount++;
        console.log(`      ✅ Corrigé automatiquement`);
      }
    }

    console.log(`\n📊 Résultat des corrections:`);
    console.log(`   • Corrections appliquées: ${correctionsCount}`);
    console.log(`   • Utilisateurs vérifiés: ${standardUsers.length}`);

    // 3. Tester les corrections
    console.log('\n3️⃣ Test des corrections...');
    
    // Simuler le calcul du dashboard
    const dashboardPremiumCount = standardUsers.filter(user => 
      user.isPremium === true || 
      user.subscription?.plan === 'premium' && 
      user.subscription?.status === 'active'
    ).length;
    
    const activePremiumCount = standardUsers.filter(user => 
      user.subscription?.plan === 'premium' && 
      user.subscription?.status === 'active'
    ).length;
    
    const premiumFlagCount = standardUsers.filter(user => 
      user.isPremium === true
    ).length;
    
    console.log(`   • Dashboard premium count: ${dashboardPremiumCount}`);
    console.log(`   • Active subscriptions: ${activePremiumCount}`);
    console.log(`   • Premium flags: ${premiumFlagCount}`);
    
    if (dashboardPremiumCount === activePremiumCount && activePremiumCount === premiumFlagCount) {
      console.log('   ✅ Toutes les incohérences ont été corrigées !');
    } else {
      console.log('   ❌ Des incohérences subsistent');
    }

    // 4. Vérifier l'API
    console.log('\n4️⃣ Vérification de l\'API...');
    
    try {
      const axios = require('axios');
      
      // Login admin
      const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
        email: 'admin@fintrace.ci',
        password: process.env.ADMIN_DEFAULT_PASSWORD
      });
      
      const token = loginResponse.data.data.token;
      
      // Récupérer le dashboard
      const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const dashboardData = dashboardResponse.data.data;
      
      console.log(`   • Dashboard utilisateurs total: ${dashboardData.users?.total || 0}`);
      console.log(`   • Dashboard utilisateurs actifs: ${dashboardData.users?.active || 0}`);
      console.log(`   • Dashboard premium actifs: ${dashboardData.users?.premium || 0}`);
      
      if (dashboardData.users?.premium === activePremiumCount) {
        console.log('   ✅ API Dashboard cohérente !');
      } else {
        console.log(`   ❌ API Dashboard incohérente: ${dashboardData.users?.premium} vs ${activePremiumCount}`);
      }
      
    } catch (apiError) {
      console.log(`   ❌ Erreur API: ${apiError.message}`);
    }

    console.log('\n🎉 Corrections terminées !');
    console.log('\n🌐 Accès admin panel:');
    console.log('   • URL: http://localhost:8080/');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

fixPremiumIncoherence();
