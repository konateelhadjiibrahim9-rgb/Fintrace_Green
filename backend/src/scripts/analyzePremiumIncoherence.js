const axios = require('axios');

async function analyzePremiumIncoherence() {
  try {
    console.log('🔍 Analyse détaillée de l\'incohérence Premium...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les utilisateurs standards
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 50 }
    });
    
    const allUsers = usersResponse.data.data.users;
    
    // Filtrer les utilisateurs standards
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );

    console.log('📊 Analyse des utilisateurs Premium:');
    
    // Analyser chaque utilisateur
    standardUsers.forEach((user, index) => {
      const isPremiumFlag = user.isPremium === true;
      const subscriptionPlan = user.subscription?.plan || 'none';
      const subscriptionStatus = user.subscription?.status || 'none';
      const isActiveSubscription = subscriptionPlan === 'premium' && subscriptionStatus === 'active';
      
      console.log(`\n${index + 1}. ${user.profile?.firstName || 'Test'} ${user.profile?.lastName || 'User'}`);
      console.log(`   Email: ${user.email || user.profile?.email}`);
      console.log(`   isPremium flag: ${isPremiumFlag}`);
      console.log(`   Subscription: ${subscriptionPlan} (${subscriptionStatus})`);
      console.log(`   Active subscription: ${isActiveSubscription}`);
      console.log(`   Cohérent: ${isPremiumFlag === isActiveSubscription ? '✅' : '❌'}`);
      
      if (isPremiumFlag !== isActiveSubscription) {
        console.log(`   ⚠️  INCOHÉRENCE DÉTECTÉE !`);
        console.log(`      Flag isPremium: ${isPremiumFlag}`);
        console.log(`      Abonnement actif: ${isActiveSubscription}`);
      }
    });

    // 3. Analyser le calcul du dashboard
    console.log('\n🔍 Analyse du calcul Dashboard Premium:');
    
    // Compter selon la logique du dashboard
    const dashboardPremiumCount = standardUsers.filter(user => 
      user.isPremium === true || 
      user.subscription?.plan === 'premium' && 
      user.subscription?.status === 'active'
    ).length;
    
    console.log(`   • Comptage dashboard (isPremium OU abonnement actif): ${dashboardPremiumCount}`);
    
    // Compter uniquement les abonnements actifs
    const activePremiumCount = standardUsers.filter(user => 
      user.subscription?.plan === 'premium' && 
      user.subscription?.status === 'active'
    ).length;
    
    console.log(`   • Abonnements actifs réels: ${activePremiumCount}`);
    
    // Compter uniquement les flags
    const premiumFlagCount = standardUsers.filter(user => 
      user.isPremium === true
    ).length;
    
    console.log(`   • Flags isPremium: ${premiumFlagCount}`);
    
    // 4. Identifier les utilisateurs problématiques
    console.log('\n🔧 Utilisateurs avec incohérences:');
    
    const problematicUsers = standardUsers.filter(user => {
      const isPremiumFlag = user.isPremium === true;
      const isActiveSubscription = user.subscription?.plan === 'premium' && user.subscription?.status === 'active';
      return isPremiumFlag !== isActiveSubscription;
    });
    
    problematicUsers.forEach((user, index) => {
      console.log(`\n${index + 1}. ${user.profile?.firstName || 'Test'} ${user.profile?.lastName || 'User'}`);
      console.log(`   Email: ${user.email || user.profile?.email}`);
      console.log(`   UID: ${user.uid}`);
      console.log(`   isPremium: ${user.isPremium}`);
      console.log(`   Subscription: ${user.subscription?.plan} (${user.subscription?.status})`);
      console.log(`   Action requise: ${user.isPremium ? 'Corriger le flag' : 'Corriger l\'abonnement'}`);
    });

    // 5. Proposer les corrections
    console.log('\n🔧 CORRECTIONS NÉCESSAIRES:');
    
    console.log('\n1. Corriger les flags isPremium incorrects:');
    const usersToFixFlag = problematicUsers.filter(user => 
      user.isPremium === true && 
      !(user.subscription?.plan === 'premium' && user.subscription?.status === 'active')
    );
    
    usersToFixFlag.forEach(user => {
      console.log(`   • ${user.profile?.firstName || 'Test'} ${user.profile?.lastName || 'User'}: isPremium doit être false`);
    });
    
    console.log('\n2. Corriger les abonnements premium incorrects:');
    const usersToFixSubscription = problematicUsers.filter(user => 
      user.isPremium === false && 
      user.subscription?.plan === 'premium' && 
      user.subscription?.status === 'active'
    );
    
    usersToFixSubscription.forEach(user => {
      console.log(`   • ${user.profile?.firstName || 'Test'} ${user.profile?.lastName || 'User'}: isPremium doit être true`);
    });

    console.log('\n🏁 Analyse terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

analyzePremiumIncoherence();
