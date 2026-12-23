const axios = require('axios');

async function simpleMetricsCheck() {
  try {
    console.log('🔍 Vérification simple des métriques manquantes...\n');

    // 1. Login
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Dashboard actuel
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboard = dashboardResponse.data.data;
    
    console.log('📊 Dashboard actuel:');
    console.log('   • users.suspended:', dashboard.users?.suspended || 'MANQUANT');
    console.log('   • users.growth:', dashboard.users?.growth || 'MANQUANT');
    console.log('   • trends.userGrowth:', dashboard.trends?.userGrowth || 'MANQUANT');
    console.log('   • business.revenue30d:', dashboard.business?.revenue30d || 'MANQUANT');
    console.log('   • trends.revenueGrowth:', dashboard.trends?.revenueGrowth || 'MANQUANT');
    console.log('   • business.totalVolume:', dashboard.business?.totalVolume || 'MANQUANT');
    console.log('   • business.avgTransactionsPerUser:', dashboard.business?.avgTransactionsPerUser || 'MANQUANT');
    console.log('   • trends.engagementRate:', dashboard.trends?.engagementRate || 'MANQUANT');

    console.log('\n🔍 Métriques manquantes identifiées:');
    
    const missing = [];
    if (!dashboard.users?.suspended) missing.push('users.suspended');
    if (!dashboard.users?.growth) missing.push('users.growth');
    if (!dashboard.trends?.userGrowth) missing.push('trends.userGrowth');
    if (!dashboard.business?.revenue30d) missing.push('business.revenue30d');
    if (!dashboard.trends?.revenueGrowth) missing.push('trends.revenueGrowth');
    if (!dashboard.business?.totalVolume) missing.push('business.totalVolume');
    if (!dashboard.business?.avgTransactionsPerUser) missing.push('business.avgTransactionsPerUser');
    if (!dashboard.trends?.engagementRate) missing.push('trends.engagementRate');
    
    console.log(`❌ ${missing.length} métriques manquantes: ${missing.join(', ')}`);

    console.log('\n🎯 Actions requises:');
    console.log('   1. Ajouter users.suspended (nombre de comptes suspendus)');
    console.log('   2. Ajouter users.growth ou trends.userGrowth (croissance 30 jours)');
    console.log('   3. Ajouter business.revenue30d ou trends.revenueGrowth (revenus 30 jours)');
    console.log('   4. Ajouter business.totalVolume (volume total transactions)');
    console.log('   5. Ajouter business.avgTransactionsPerUser (moyenne transactions/utilisateur)');
    console.log('   6. Ajouter trends.engagementRate (taux d\'engagement)');

    console.log('\n🏁 Vérification terminée');

  } catch (error) {
    console.log('❌ Erreur:', error.message);
  }
}

simpleMetricsCheck();
