const axios = require('axios');

async function testFixedDashboard() {
  try {
    console.log('🧪 Test du dashboard APRÈS CORRECTION...');
    
    const response = await axios.get('http://localhost:3000/api/counters/dashboard', {
      headers: {
        'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo'
      },
      timeout: 30000
    });
    
    console.log('✅ Dashboard API répond correctement!');
    
    const data = response.data.data;
    
    console.log('\n📊 DONNÉES DU DASHBOARD CORRIGÉ:');
    console.log('='.repeat(50));
    
    console.log(`👥 Utilisateurs:`);
    console.log(`   Total: ${data.users.total}`);
    console.log(`   Actifs: ${data.users.active}`);
    console.log(`   Nouveaux ce mois: ${data.users.newThisMonth}`);
    console.log(`   Croissance: ${data.users.growth}%`);
    
    console.log(`\n💳 Abonnements:`);
    console.log(`   Total: ${data.subscriptions.total}`);
    console.log(`   Actifs: ${data.subscriptions.active}`);
    console.log(`   Essai: ${data.subscriptions.trial}`);
    console.log(`   Revenus: ${data.subscriptions.revenue} FCFA`);
    console.log(`   Croissance: ${data.subscriptions.growth}%`);
    
    console.log(`\n💰 Transactions:`);
    console.log(`   Total: ${data.transactions.total}`);
    console.log(`   Aujourd'hui: ${data.transactions.today}`);
    console.log(`   Ce mois: ${data.transactions.thisMonth}`);
    console.log(`   Revenus: ${data.transactions.revenue} FCFA`);
    console.log(`   Dépenses: ${data.transactions.expenses} FCFA`);
    console.log(`   Flux net: ${data.transactions.netFlow} FCFA`);
    console.log(`   Croissance: ${data.transactions.growth}%`);
    
    console.log(`\n📈 Tendances:`);
    console.log(`   Croissance utilisateurs: ${data.trends.userGrowth}%`);
    console.log(`   Croissance abonnements: ${data.trends.subscriptionGrowth}%`);
    console.log(`   Croissance transactions: ${data.trends.transactionGrowth}%`);
    
    // Vérifier que les transactions sont bien présentes
    if (data.transactions.total > 0) {
      console.log('\n🎉 SUCCÈS: Les transactions sont maintenant visibles dans le dashboard!');
      console.log('✅ Le problème de synchronisation est RÉSOLU');
    } else {
      console.log('\n❌ PROBLÈME: Les transactions sont toujours à 0');
    }
    
    console.log('\n📋 TEST TERMINÉ');
    
  } catch (error) {
    console.error('❌ Erreur lors du test:', error.message);
    if (error.code === 'ECONNRESET') {
      console.log('⚠️ Le serveur redémarre peut-être');
    }
  }
}

testFixedDashboard();
