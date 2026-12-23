const axios = require('axios');

async function checkDashboardAPI() {
  try {
    console.log('🔍 Vérification de l\'API Dashboard...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer le dashboard
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboardData = dashboardResponse.data.data;
    
    console.log('📊 Données Dashboard complètes:');
    console.log(JSON.stringify(dashboardData, null, 2));
    
    console.log('\n🔍 Analyse des métriques manquantes:');
    
    // Vérifier les métriques attendues par le frontend
    const expectedMetrics = {
      users: {
        total: dashboardData.users?.total || 0,
        active: dashboardData.users?.active || 0,
        premium: dashboardData.users?.premium || 0,
        newThisMonth: dashboardData.users?.newThisMonth || 0,
        conversionRate: dashboardData.users?.conversionRate || 0
      },
      subscriptions: {
        premium: dashboardData.subscriptions?.premium || 0,
        trial: dashboardData.subscriptions?.trial || 0,
        revenue: dashboardData.subscriptions?.revenue || 0
      },
      transactions: {
        total: dashboardData.transactions?.total || 0,
        today: dashboardData.transactions?.today || 0
      }
    };
    
    console.log('\n📈 Métriques actuelles:');
    console.log('   👥 Utilisateurs:');
    console.log(`      • Total: ${expectedMetrics.users.total}`);
    console.log(`      • Actifs: ${expectedMetrics.users.active}`);
    console.log(`      • Premium: ${expectedMetrics.users.premium}`);
    console.log(`      • Nouveaux ce mois: ${expectedMetrics.users.newThisMonth}`);
    console.log(`      • Taux conversion: ${expectedMetrics.users.conversionRate}%`);
    
    console.log('\n   💳 Abonnements:');
    console.log(`      • Premium actifs: ${expectedMetrics.subscriptions.premium}`);
    console.log(`      • En essai: ${expectedMetrics.subscriptions.trial}`);
    console.log(`      • Revenus: ${expectedMetrics.subscriptions.revenue} XOF`);
    
    console.log('\n   💰 Transactions:');
    console.log(`      • Total: ${expectedMetrics.transactions.total}`);
    console.log(`      • Aujourd\'hui: ${expectedMetrics.transactions.today}`);
    
    // 3. Identifier les métriques manquantes
    console.log('\n🔧 Métriques à compléter:');
    
    const missingMetrics = [];
    
    if (!dashboardData.subscriptions || !dashboardData.subscriptions.trial) {
      missingMetrics.push('subscriptions.trial (utilisateurs en essai)');
    }
    
    if (!dashboardData.transactions || !dashboardData.transactions.total) {
      missingMetrics.push('transactions.total (nombre total de transactions)');
    }
    
    if (!dashboardData.transactions || !dashboardData.transactions.today) {
      missingMetrics.push('transactions.today (transactions du jour)');
    }
    
    if (!dashboardData.subscriptions || !dashboardData.subscriptions.revenue) {
      missingMetrics.push('subscriptions.revenue (revenus)');
    }
    
    if (missingMetrics.length > 0) {
      console.log(`   ❌ Métriques manquantes: ${missingMetrics.join(', ')}`);
    } else {
      console.log('   ✅ Toutes les métriques sont présentes');
    }

    console.log('\n🏁 Vérification terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

checkDashboardAPI();
