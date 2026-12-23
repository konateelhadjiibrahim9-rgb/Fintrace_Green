const axios = require('axios');

async function testDashboardStructure() {
  try {
    console.log('🔍 Test de la structure complète du Dashboard...\n');

    // 1. Login
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Dashboard complet
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboard = dashboardResponse.data.data;
    
    console.log('📊 Structure complète du Dashboard:');
    console.log(JSON.stringify(dashboard, null, 2));
    
    console.log('\n🔍 Vérification des métriques ajoutées:');
    
    const metrics = [
      { path: 'users.suspended', expected: 'number', found: typeof dashboard.users?.suspended === 'number' },
      { path: 'users.growth', expected: 'string', found: typeof dashboard.users?.growth === 'string' },
      { path: 'business.revenue30d', expected: 'number', found: typeof dashboard.business?.revenue30d === 'number' },
      { path: 'business.totalVolume', expected: 'number', found: typeof dashboard.business?.totalVolume === 'number' },
      { path: 'business.avgTransactionsPerUser', expected: 'number', found: typeof dashboard.business?.avgTransactionsPerUser === 'number' },
      { path: 'trends.userGrowth', expected: 'string', found: typeof dashboard.trends?.userGrowth === 'string' },
      { path: 'trends.revenueGrowth', expected: 'string', found: typeof dashboard.trends?.revenueGrowth === 'string' },
      { path: 'trends.engagementRate', expected: 'string', found: typeof dashboard.trends?.engagementRate === 'string' }
    ];
    
    let allFound = true;
    metrics.forEach(metric => {
      const status = metric.found ? '✅' : '❌';
      console.log(`   ${status} ${metric.path}: ${typeof dashboard[metric.path.split('.')[0]]?.[metric.path.split('.')[1]]} (attendu: ${metric.expected})`);
      if (!metric.found) allFound = false;
    });
    
    console.log(`\n🎯 Résultat global: ${allFound ? '✅ Toutes les métriques sont présentes' : '❌ Des métriques manquent'}`);

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur:', error.message);
  }
}

testDashboardStructure();
