const axios = require('axios');

async function analyzeMissingMetrics() {
  try {
    console.log('🔍 Analyse des métriques manquantes du Dashboard...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les données actuelles du dashboard
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboardData = dashboardResponse.data.data;
    
    // 3. Récupérer les utilisateurs pour calculer les métriques manquantes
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

    // 4. Récupérer les transactions pour les calculs
    const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 200 }
    });
    
    const allTransactions = transactionsResponse.data.data.transactions || [];

    console.log('📊 Métriques actuelles du Dashboard:');
    console.log('   • Utilisateurs:', dashboardData.users || {});
    console.log('   • Abonnements:', dashboardData.subscriptions || {});
    console.log('   • Transactions:', dashboardData.transactions || {});
    console.log('   • Business:', dashboardData.business || {});
    console.log('   • Tendances:', dashboardData.trends || {});

    console.log('\n🔍 Métriques manquantes identifiées:');
    
    const missingMetrics = [];
    
    // 1. Comptes suspendus
    const suspendedUsers = standardUsers.filter(user => user.isActive === false);
    if (!dashboardData.users?.suspended) {
      missingMetrics.push({
        name: 'users.suspended',
        description: 'Nombre de comptes suspendus',
        value: suspendedUsers.length,
        current: 'Non disponible'
      });
    }
    
    // 2. Croissance utilisateurs (30 derniers jours)
    if (!dashboardData.users?.growth || !dashboardData.trends?.userGrowth) {
      missingMetrics.push({
        name: 'users.growth / trends.userGrowth',
        description: 'Croissance des utilisateurs sur 30 jours',
        value: 'À calculer',
        current: 'Non disponible'
      });
    }
    
    // 3. Revenus (30 derniers jours)
    if (!dashboardData.business?.revenue30d || !dashboardData.trends?.revenueGrowth) {
      missingMetrics.push({
        name: 'business.revenue30d / trends.revenueGrowth',
        description: 'Revenus sur les 30 derniers jours',
        value: 'À calculer',
        current: 'Non disponible'
      });
    }
    
    // 4. Volume total des transactions
    if (!dashboardData.business?.totalVolume) {
      missingMetrics.push({
        name: 'business.totalVolume',
        description: 'Volume total des transactions',
        value: allTransactions.reduce((sum, tx) => sum + (tx.amount || 0), 0),
        current: 'Non disponible'
      });
    }
    
    // 5. Moyenne de transactions par utilisateur
    const avgTransactionsPerUser = standardUsers.length > 0 ? 
      (allTransactions.length / standardUsers.length).toFixed(1) : 0;
    
    if (!dashboardData.business?.avgTransactionsPerUser) {
      missingMetrics.push({
        name: 'business.avgTransactionsPerUser',
        description: 'Moyenne de transactions par utilisateur',
        value: avgTransactionsPerUser,
        current: 'Non disponible'
      });
    }
    
    // 6. Taux d'engagement
    const activeUsers = standardUsers.filter(user => user.isActive !== false);
    const engagementRate = standardUsers.length > 0 ? 
      ((activeUsers.length / standardUsers.length) * 100).toFixed(1) : 0;
    
    if (!dashboardData.trends?.engagementRate) {
      missingMetrics.push({
        name: 'trends.engagementRate',
        description: 'Taux d\'engagement des utilisateurs',
        value: engagementRate + '%',
        current: 'Non disponible'
      });
    }

    console.log(`\n❌ ${missingMetrics.length} métrique(s) manquante(s):`);
    missingMetrics.forEach((metric, index) => {
      console.log(`\n${index + 1}. ${metric.name}`);
      console.log(`   Description: ${metric.description}`);
      console.log(`   Valeur calculée: ${metric.value}`);
      console.log(`   Disponibilité: ${metric.current}`);
    });

    // 5. Calculs détaillés pour implémentation
    console.log('\n📈 Calculs détaillés pour implémentation:');
    
    console.log('\n👥 Utilisateurs:');
    console.log(`   • Total: ${standardUsers.length}`);
    console.log(`   • Actifs: ${activeUsers.length}`);
    console.log(`   • Suspendus: ${suspendedUsers.length}`);
    console.log(`   • Premium: ${standardUsers.filter(u => u.subscription?.plan === 'premium' && u.subscription?.status === 'active').length}`);
    console.log(`   • Essai: ${standardUsers.filter(u => u.subscription?.plan === 'premium' && u.subscription?.status === 'trial').length}`);
    
    console.log('\n💰 Transactions:');
    console.log(`   • Total: ${allTransactions.length}`);
    console.log(`   • Volume total: ${allTransactions.reduce((sum, tx) => sum + (tx.amount || 0), 0).toLocaleString('fr-FR')} XOF`);
    console.log(`   • Moyenne/utilisateur: ${avgTransactionsPerUser}`);
    console.log(`   • 30 derniers jours: ${allTransactions.filter(tx => {
      const txDate = new Date(tx.date);
      const thirtyDaysAgo = new Date(Date.now() - (30 * 24 * 60 * 60 * 1000));
      return txDate >= thirtyDaysAgo;
    }).length}`);
    
    console.log('\n💵 Revenus (30 jours):');
    const thirtyDaysAgo = new Date(Date.now() - (30 * 24 * 60 * 60 * 1000));
    const recentTransactions = allTransactions.filter(tx => {
      const txDate = new Date(tx.date);
      return txDate >= thirtyDaysAgo;
    });
    const revenue30d = recentTransactions.reduce((sum, tx) => sum + (tx.amount || 0), 0);
    console.log(`   • Revenus 30j: ${revenue30d.toLocaleString('fr-FR')} XOF`);
    console.log(`   • Croissance: ${dashboardData.business?.totalRevenue ? ((revenue30d - dashboardData.business.totalRevenue) / dashboardData.business.totalRevenue * 100).toFixed(1) : 'N/A'}%`);

    console.log('\n🏁 Analyse terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

analyzeMissingMetrics();
