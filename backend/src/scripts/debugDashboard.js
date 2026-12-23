const axios = require('axios');

async function debugDashboard() {
  try {
    console.log('🔍 Débogage du Dashboard...\n');

    // 1. Login
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Test direct de l'API dashboard avec logs
    console.log('2️⃣ Test API Dashboard avec débogage...');
    
    try {
      const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
        headers: { 'Authorization': `Bearer ${token}` },
        timeout: 30000 // 30 secondes timeout
      });
      
      const dashboard = dashboardResponse.data.data;
      
      console.log('📊 Données complètes du Dashboard:');
      console.log(JSON.stringify(dashboard, null, 2));
      
      console.log('\n📊 Données spécifiques:');
      console.log('   • Users:', dashboard.users);
      console.log('   • Business:', dashboard.business);
      console.log('   • Transactions:', dashboard.transactions);
      console.log('   • ESG:', dashboard.esg);
      console.log('   • Trends:', dashboard.trends);
      
      console.log('\n🔍 Analyse des transactions:');
      console.log('   • API Dashboard transactions:', dashboard.transactions?.total || 0);
      console.log('   • API Dashboard today:', dashboard.transactions?.today || 0);
      console.log('   • API Dashboard volume:', dashboard.business?.totalVolume || 0);
      console.log('   • API Dashboard revenue:', dashboard.business?.totalRevenue || 0);
      
      // 3. Vérifier si le problème vient du calcul
      console.log('\n3️⃣ Test du calcul manuel...');
      
      const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
        headers: { 'Authorization': `Bearer ${token}` },
        params: { page: 1, limit: 100 }
      });
      
      const allTransactions = transactionsResponse.data.data.transactions || [];
      console.log(`   • Transactions API: ${allTransactions.length}`);
      
      // Calculer les transactions du jour
      const today = new Date();
      const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
      const todayEnd = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1);
      
      const todayTransactions = allTransactions.filter(tx => {
        const txDate = tx.date;
        if (txDate) {
          let date;
          if (txDate.toDate && typeof txDate.toDate === 'function') {
            date = txDate.toDate();
          } else if (typeof txDate === 'string') {
            date = new Date(txDate);
          } else if (typeof txDate === 'object' && typeof txDate._seconds === 'number') {
            date = new Date(txDate._seconds * 1000);
          }
          
          if (date && !isNaN(date.getTime())) {
            return date >= todayStart && date < todayEnd;
          }
        }
        return false;
      }).length;
      
      const totalRevenue = allTransactions.reduce((sum, tx) => sum + (tx.amount || 0), 0);
      
      console.log('\n📊 Résultats du calcul manuel:');
      console.log(`   • Total transactions: ${allTransactions.length}`);
      console.log(`   • Transactions aujourd'hui: ${todayTransactions}`);
      console.log(`   • Revenus totaux: ${totalRevenue.toLocaleString('fr-FR')} XOF`);
      
      console.log('\n🔍 Comparaison finale:');
      console.log(`   • Dashboard total: ${dashboard.transactions?.total || 0} vs Manuel: ${allTransactions.length}`);
      console.log(`   • Dashboard today: ${dashboard.transactions?.today || 0} vs Manuel: ${todayTransactions}`);
      console.log(`   • Dashboard revenue: ${(dashboard.business?.totalRevenue || 0).toLocaleString('fr-FR')} vs Manuel: ${totalRevenue.toLocaleString('fr-FR')}`);
      
      if (dashboard.transactions?.total === allTransactions.length) {
        console.log('✅ Les transactions sont synchronisées !');
      } else {
        console.log('❌ Les transactions ne sont PAS synchronisées !');
        console.log('\n🔧 Solutions possibles:');
        console.log('1. Vider le cache du navigateur');
        console.log('2. Redémarrer le backend');
        console.log('3. Forcer le rafraîchissement de la page');
        console.log('4. Vérifier les erreurs dans les logs du backend');
      }
      
    } catch (apiError) {
      console.log('❌ Erreur API Dashboard:', apiError.message);
      if (apiError.response) {
        console.log('   • Status:', apiError.response.status);
        console.log('   • Data:', apiError.response.data);
      }
    }

    console.log('\n🏁 Débogage terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

debugDashboard();
