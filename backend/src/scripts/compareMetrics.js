const axios = require('axios');

async function compareMetrics() {
  try {
    console.log('🔍 Comparaison des métriques Dashboard vs Abonnements...\n');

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
    console.log(`   • Premium actifs: ${dashboard.users?.premium || 0}`);
    console.log(`   • Abonnements en essai: ${dashboard.users?.trial || 0}`);
    console.log(`   • Revenus totaux: ${(dashboard.business?.totalRevenue || 0).toLocaleString('fr-FR')} XOF`);

    // 3. Récupérer les métriques des Abonnements
    console.log('\n3️⃣ Métriques des Abonnements...');
    const subscriptionsResponse = await axios.get('http://localhost:3000/api/subscriptions/stats', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const subscriptions = subscriptionsResponse.data.data;
    
    console.log('📊 Métriques Abonnements:');
    console.log(`   • Total abonnements: ${subscriptions.total || 0}`);
    console.log(`   • En essai: ${subscriptions.trial || 0}`);
    console.log(`   • Revenus: ${(subscriptions.revenue || 0).toLocaleString('fr-FR')} XOF`);

    // 4. Récupérer les données brutes pour vérification
    console.log('\n4️⃣ Données brutes des abonnements...');
    const allSubscriptionsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    
    const allSubs = allSubscriptionsResponse.data.data.subscriptions || [];
    
    // Calculer les vraies métriques
    const realMetrics = {
      total: allSubs.length,
      active: allSubs.filter(sub => sub.status === 'active').length,
      trial: allSubs.filter(sub => sub.status === 'trial').length,
      premium: allSubs.filter(sub => sub.status === 'active' && sub.tier === 'Premium').length,
      revenue: allSubs.filter(sub => sub.status === 'active' && sub.price > 0)
        .reduce((sum, sub) => sum + sub.price, 0)
    };
    
    console.log('📊 Métriques Réelles (calculées):');
    console.log(`   • Total abonnements: ${realMetrics.total}`);
    console.log(`   • Actifs: ${realMetrics.active}`);
    console.log(`   • En essai: ${realMetrics.trial}`);
    console.log(`   • Premium actifs: ${realMetrics.premium}`);
    console.log(`   • Revenus: ${realMetrics.revenue.toLocaleString('fr-FR')} XOF`);

    // 5. Comparaison détaillée
    console.log('\n5️⃣ Comparaison détaillée:');
    
    const comparisons = [
      {
        name: 'Premium actifs',
        dashboard: dashboard.users?.premium || 0,
        subscriptions: realMetrics.premium,
        expected: realMetrics.premium
      },
      {
        name: 'Abonnements en essai',
        dashboard: dashboard.users?.trial || 0,
        subscriptions: realMetrics.trial,
        expected: realMetrics.trial
      },
      {
        name: 'Revenus totaux',
        dashboard: dashboard.business?.totalRevenue || 0,
        subscriptions: realMetrics.revenue,
        expected: realMetrics.revenue
      },
      {
        name: 'Total abonnements',
        dashboard: dashboard.users?.total || 0,
        subscriptions: realMetrics.total,
        expected: realMetrics.total
      }
    ];
    
    let hasInconsistencies = false;
    
    comparisons.forEach(comp => {
      const dashboardStatus = comp.dashboard === comp.expected ? '✅' : '❌';
      const subscriptionsStatus = comp.subscriptions === comp.expected ? '✅' : '❌';
      
      console.log(`\n   ${comp.name}:`);
      console.log(`     Dashboard: ${dashboardStatus} ${comp.dashboard} (attendu: ${comp.expected})`);
      console.log(`     Abonnements: ${subscriptionsStatus} ${comp.subscriptions} (attendu: ${comp.expected})`);
      
      if (comp.dashboard !== comp.expected || comp.subscriptions !== comp.expected) {
        hasInconsistencies = true;
      }
    });

    // 6. Diagnostic
    console.log('\n6️⃣ Diagnostic:');
    if (hasInconsistencies) {
      console.log('❌ INCONSISTENCES DÉTECTÉES:');
      console.log('   • Les métriques du Dashboard ne correspondent pas aux données réelles');
      console.log('   • Les métriques des Abonnements peuvent aussi être incorrectes');
      console.log('   • Problème de calcul ou de synchronisation');
      
      console.log('\n🔧 Actions nécessaires:');
      console.log('1. Corriger le calcul des métriques dans le Dashboard');
      console.log('2. S\'assurer que les deux APIs utilisent les mêmes données');
      console.log('3. Mettre à jour les calculs pour cohérence');
      
    } else {
      console.log('✅ MÉTRIQUES SYNCHRONISÉES:');
      console.log('   • Dashboard et Abonnements sont cohérents');
      console.log('   • Toutes les métriques correspondent aux données réelles');
    }

    console.log('\n🌐 Accès pour vérification:');
    console.log('   • Dashboard: http://localhost:8080/');
    console.log('   • Abonnements: http://localhost:8080/subscriptions');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Comparaison terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

compareMetrics();
