const axios = require('axios');

async function finalDashboardTest() {
  try {
    console.log('🎯 TEST FINAL - Dashboard Complet');
    console.log('='.repeat(60));
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    // Test the main dashboard endpoint
    console.log('\n📡 Test /api/analytics/dashboard');
    const response = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` },
      timeout: 15000
    });
    
    const data = response.data.data;
    
    console.log('\n📊 DONNÉES DU DASHBOARD:');
    console.log('='.repeat(60));
    
    // Card 1: Utilisateurs
    console.log('\n👥 Carte 1: Utilisateurs');
    console.log(`   Valeur principale: ${data.users?.total} (attendu: 2)`);
    console.log(`   Sous-titre: ${data.users?.newThisMonth} ce mois (attendu: 2)`);
    console.log(`   Tendance: +${data.users?.newThisMonth || 0}`);
    
    // Card 2: Premium actifs
    console.log('\n👑 Carte 2: Premium actifs');
    console.log(`   Valeur principale: ${data.users?.premium} (attendu: 1)`);
    console.log(`   Sous-titre: ${data.users?.trial} en essai (attendu: 1)`);
    
    // Card 3: Transactions
    console.log('\n🔄 Carte 3: Transactions');
    console.log(`   Valeur principale: ${data.transactions?.total} (attendu: 18)`);
    console.log(`   Sous-titre: ${data.transactions?.today} aujourd'hui (attendu: 14)`);
    
    // Card 4: Revenus
    console.log('\n💰 Carte 4: Revenus');
    const revenue = data.business?.totalRevenue || data.subscriptions?.revenue || 0;
    console.log(`   Valeur principale: ${revenue} FCFA`);
    console.log(`   Sous-titre: Taux conv. ${data.users?.conversionRate || 0}%`);
    
    // Secondary stats
    console.log('\n📈 Statistiques secondaires:');
    console.log(`   Utilisateurs actifs: ${data.users?.active} (attendu: 2)`);
    console.log(`   Comptes suspendus: ${data.users?.suspended} (attendu: 0)`);
    console.log(`   Volume total: ${data.transactions?.totalVolume} FCFA`);
    console.log(`   Tx/utilisateur (moy.): ${data.transactions?.averagePerUser}`);
    
    // Verification
    console.log('\n✅ VÉRIFICATION:');
    console.log('='.repeat(60));
    
    const checks = [
      { name: 'Utilisateurs', value: data.users?.total, expected: 2 },
      { name: 'Premium', value: data.users?.premium, expected: 1 },
      { name: 'Transactions', value: data.transactions?.total, expected: 18 },
    ];
    
    let allPassed = true;
    checks.forEach(check => {
      const passed = check.value === check.expected;
      console.log(`${passed ? '✅' : '❌'} ${check.name}: ${check.value} (attendu: ${check.expected})`);
      if (!passed) allPassed = false;
    });
    
    if (allPassed) {
      console.log('\n🎉 SUCCÈS! Le dashboard doit maintenant afficher:');
      console.log('   - 2 Utilisateurs (+2 ce mois)');
      console.log('   - 1 Premium actifs (1 en essai)');
      console.log('   - 18 Transactions (14 aujourd\'hui)');
      console.log('   - Revenus correspondants');
      console.log('\n✅ Le problème de synchronisation est RÉSOLU !');
    } else {
      console.log('\n❌ Certains problèmes persistent');
    }
    
    console.log('\n📋 TEST TERMINÉ');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
}

finalDashboardTest();
