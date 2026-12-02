const axios = require('axios');

async function testDashboardAPI() {
  try {
    console.log('🔍 Test direct de l\'API Dashboard...\n');

    // 1. Login
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Test API Dashboard
    console.log('2️⃣ Test API Dashboard...');
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboard = dashboardResponse.data.data;
    
    console.log('📊 Résultat API Dashboard:');
    console.log('   • Transactions totales:', dashboard.transactions?.total || 0);
    console.log('   • Transactions aujourd\'hui:', dashboard.transactions?.today || 0);
    console.log('   • Volume total:', dashboard.business?.totalVolume || 0);
    console.log('   • Revenus totaux:', dashboard.business?.totalRevenue || 0);
    console.log('   • Revenus 30j:', dashboard.business?.revenue30d || 0);

    // 3. Test API Transactions
    console.log('\n3️⃣ Test API Transactions...');
    const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    
    const transactions = transactionsResponse.data.data.transactions || [];
    console.log('📊 Résultat API Transactions:');
    console.log('   • Transactions trouvées:', transactions.length);

    // 4. Comparaison
    console.log('\n4️⃣ Comparaison:');
    const dashboardTransactions = dashboard.transactions?.total || 0;
    const apiTransactions = transactions.length;
    
    if (dashboardTransactions === apiTransactions) {
      console.log('✅ Les transactions sont synchronisées');
    } else {
      console.log('❌ Incohérence détectée:');
      console.log(`   • Dashboard: ${dashboardTransactions}`);
      console.log(`   • API transactions: ${apiTransactions}`);
      console.log(`   • Différence: ${Math.abs(dashboardTransactions - apiTransactions)}`);
    }

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur:', error.message);
  }
}

testDashboardAPI();
