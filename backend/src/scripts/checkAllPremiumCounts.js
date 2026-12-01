const axios = require('axios');

async function checkAllPremiumCounts() {
  try {
    console.log('🔍 Vérification complète des comptages Premium...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Vérifier toutes les sources de données
    console.log('2️⃣ Vérification de toutes les sources de données...');
    
    // Dashboard
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    const dashboard = dashboardResponse.data.data;
    
    // Subscriptions stats
    const subsStatsResponse = await axios.get('http://localhost:3000/api/subscriptions/stats', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    const subsStats = subsStatsResponse.data.data;
    
    // Subscriptions détaillées
    const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    const allSubs = subsResponse.data.data.subscriptions || [];
    
    // Utilisateurs
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    const allUsers = usersResponse.data.data.users || [];
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );

    console.log('📊 Comparaison des comptages Premium:');
    console.log(`   • Dashboard (users.premium): ${dashboard.users?.premium || 0}`);
    console.log(`   • Subscriptions stats (active): ${subsStats.active || 0}`);
    console.log(`   • Subscriptions détaillées: ${allSubs.filter(sub => sub.tier === 'Premium' && sub.status === 'active').length}`);
    console.log(`   • Utilisateurs (subscription.plan): ${standardUsers.filter(user => user.subscription?.plan === 'premium' && user.subscription?.status === 'active').length}`);

    // 3. Analyse détaillée
    console.log('\n3️⃣ Analyse détaillée des Premium:');
    
    const premiumSubs = allSubs.filter(sub => sub.tier === 'Premium');
    const premiumUsers = standardUsers.filter(user => user.subscription?.plan === 'premium');
    
    console.log('\n📋 Collection Subscriptions:');
    premiumSubs.forEach((sub, index) => {
      const isActive = sub.status === 'active';
      console.log(`   ${index + 1}. ${sub.userName || sub.userId} - ${sub.tier} (${sub.status}) ${isActive ? '✅' : '❌'}`);
    });
    
    console.log('\n📋 Utilisateurs (profiles):');
    premiumUsers.forEach((user, index) => {
      const isActive = user.subscription?.status === 'active';
      console.log(`   ${index + 1}. ${user.profile?.firstName || user.email} - ${user.subscription?.plan} (${user.subscription?.status}) ${isActive ? '✅' : '❌'}`);
    });

    // 4. Comptages précis
    console.log('\n4️⃣ Comptages précis:');
    
    const subsPremiumActive = premiumSubs.filter(sub => sub.status === 'active').length;
    const subsPremiumTotal = premiumSubs.length;
    const usersPremiumActive = premiumUsers.filter(user => user.subscription?.status === 'active').length;
    const usersPremiumTotal = premiumUsers.length;
    
    console.log(`   • Subscriptions - Premium actifs: ${subsPremiumActive}/${subsPremiumTotal}`);
    console.log(`   • Utilisateurs - Premium actifs: ${usersPremiumActive}/${usersPremiumTotal}`);
    console.log(`   • Dashboard affiche: ${dashboard.users?.premium}`);

    // 5. Diagnostic
    console.log('\n5️⃣ Diagnostic:');
    
    if (dashboard.users?.premium === subsPremiumActive && subsPremiumActive === usersPremiumActive) {
      console.log('✅ TOUS LES COMPTAGES SONT COHÉRENTS');
      console.log(`   • Premium actifs réels: ${subsPremiumActive}`);
      console.log(`   • Dashboard affiche correctement: ${dashboard.users?.premium}`);
      
      if (subsPremiumActive === 4) {
        console.log('\n📝 Rappel des 4 Premium actifs:');
        premiumSubs.filter(sub => sub.status === 'active').forEach((sub, index) => {
          console.log(`   ${index + 1}. ${sub.userName || sub.userId} - ${sub.tier} (${sub.status})`);
        });
        
        console.log('\n❓ Question: Où voyez-vous 8 Premium actifs?');
        console.log('   • Page des abonnements?');
        console.log('   • Autre page?');
        console.log('   • Ancien cache?');
        
      }
      
    } else {
      console.log('❌ INCOHÉRENCES DÉTECTÉES');
      console.log(`   • Dashboard: ${dashboard.users?.premium}`);
      console.log(`   • Subscriptions: ${subsPremiumActive}`);
      console.log(`   • Utilisateurs: ${usersPremiumActive}`);
    }

    console.log('\n🌐 Vérification visuelle recommandée:');
    console.log('   • Dashboard: http://localhost:8080/');
    console.log('   • Abonnements: http://localhost:8080/subscriptions');
    console.log('   • Filtrer sur "Premium" dans la page abonnements');
    console.log('   • Vider le cache du navigateur (Ctrl+F5)');

    console.log('\n🏁 Vérification terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

checkAllPremiumCounts();
