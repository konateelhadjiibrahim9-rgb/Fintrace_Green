const axios = require('axios');

async function debugPremiumCount() {
  try {
    console.log('🔍 Debug du comptage des Premium actifs...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les métriques du Dashboard
    console.log('2️⃣ Métriques du Dashboard...');
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboard = dashboardResponse.data.data;
    
    console.log('📊 Métriques Dashboard:');
    console.log(`   • Premium actifs (Dashboard): ${dashboard.users?.premium || 0}`);
    console.log(`   • Total abonnements: ${dashboard.users?.total || 0}`);
    console.log(`   • Abonnements en essai: ${dashboard.users?.trial || 0}`);

    // 3. Récupérer les abonnements bruts
    console.log('\n3️⃣ Analyse détaillée des abonnements...');
    const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    
    const allSubs = subsResponse.data.data.subscriptions || [];
    
    console.log(`📊 Total abonnements bruts: ${allSubs.length}`);
    
    // Analyser les abonnements Premium
    const premiumSubs = allSubs.filter(sub => sub.tier === 'Premium');
    const activePremiumSubs = premiumSubs.filter(sub => sub.status === 'active');
    const trialPremiumSubs = premiumSubs.filter(sub => sub.status === 'trial');
    
    console.log(`\n📈 Analyse des Premium:`);
    console.log(`   • Total Premium: ${premiumSubs.length}`);
    console.log(`   • Premium actifs: ${activePremiumSubs.length}`);
    console.log(`   • Premium en essai: ${trialPremiumSubs.length}`);
    
    // Lister tous les Premium
    console.log(`\n📋 Détail des abonnements Premium:`);
    premiumSubs.forEach((sub, index) => {
      console.log(`   ${index + 1}. ${sub.userName || sub.userId}`);
      console.log(`      • Tier: ${sub.tier}`);
      console.log(`      • Statut: ${sub.status}`);
      console.log(`      • Prix: ${sub.price ? sub.price.toLocaleString('fr-FR') + ' XOF' : 'Gratuit'}`);
      console.log(`      • Début: ${sub.startDate ? new Date(sub.startDate).toLocaleDateString('fr-FR') : 'N/A'}`);
      console.log(`      • Fin: ${sub.endDate ? new Date(sub.endDate).toLocaleDateString('fr-FR') : 'N/A'}`);
    });

    // 4. Comparaison avec les utilisateurs
    console.log('\n4️⃣ Vérification avec les utilisateurs...');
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
    
    console.log(`📊 Utilisateurs standards: ${standardUsers.length}`);
    
    // Compter les Premium selon les utilisateurs
    const premiumUsers = standardUsers.filter(user => 
      user.subscription?.plan === 'premium' && user.subscription?.status === 'active'
    );
    
    console.log(`   • Premium actifs (selon utilisateurs): ${premiumUsers.length}`);
    
    // Lister les utilisateurs Premium
    console.log(`\n📋 Utilisateurs avec subscription premium:`);
    standardUsers.filter(user => user.subscription?.plan === 'premium').forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.profile?.firstName || user.profile?.lastName || user.email}`);
      console.log(`      • Plan: ${user.subscription?.plan}`);
      console.log(`      • Statut: ${user.subscription?.status}`);
      console.log(`      • isActive: ${user.isActive}`);
    });

    // 5. Diagnostic
    console.log('\n5️⃣ Diagnostic:');
    console.log(`   • Dashboard affiche: ${dashboard.users?.premium} Premium actifs`);
    console.log(`   • Subscriptions (collection): ${activePremiumSubs.length} Premium actifs`);
    console.log(`   • Utilisateurs (profiles): ${premiumUsers.length} Premium actifs`);
    
    if (dashboard.users?.premium !== activePremiumSubs.length) {
      console.log(`\n❌ INCOHÉRENCE DÉTECTÉE:`);
      console.log(`   • Le dashboard n'utilise pas le bon calcul`);
      console.log(`   • Dashboard: ${dashboard.users?.premium} vs Réel: ${activePremiumSubs.length}`);
      console.log(`   • Différence: ${Math.abs((dashboard.users?.premium || 0) - activePremiumSubs.length)}`);
      
      console.log(`\n🔧 Correction nécessaire:`);
      console.log(`   • Le dashboard doit utiliser: ${activePremiumSubs.length} Premium actifs`);
      console.log(`   • Source de données: collection subscriptions`);
      console.log(`   • Filtre: tier === 'Premium' && status === 'active'`);
      
    } else {
      console.log(`\n✅ COHÉRENCE PARFAITE:`);
      console.log(`   • Dashboard et données réelles correspondent`);
    }

    console.log('\n🏁 Debug terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

debugPremiumCount();
