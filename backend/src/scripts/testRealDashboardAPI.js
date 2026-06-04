const axios = require('axios');

async function testRealDashboardAPI() {
  try {
    console.log('🧪 Test du VRAI endpoint dashboard (/analytics/dashboard)...');
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    // Test the endpoint the frontend actually uses
    console.log('\n📡 Test 1: /analytics/dashboard (endpoint utilisé par le frontend)');
    try {
      const analyticsResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
        headers: { 'Authorization': `Bearer ${token}` },
        timeout: 15000
      });
      
      console.log('✅ Endpoint /analytics/dashboard répond');
      const data = analyticsResponse.data.data;
      
      console.log('\n📊 Structure retournée:');
      console.log('users:', JSON.stringify(data.users, null, 2));
      console.log('subscriptions:', JSON.stringify(data.subscriptions, null, 2));
      console.log('transactions:', JSON.stringify(data.transactions, null, 2));
      
      // Check if the structure matches what frontend expects
      console.log('\n🔍 Vérification compatibilité frontend:');
      console.log(`✅ users.total: ${data.users?.total} (attendu: 2)`);
      console.log(`✅ users.active: ${data.users?.active} (attendu: 2)`);
      console.log(`✅ users.newThisMonth: ${data.users?.newThisMonth}`);
      console.log(`✅ users.premium: ${data.users?.premium} (attendu: défini dans subscriptions)`);
      console.log(`✅ users.trial: ${data.users?.trial} (attendu: défini dans subscriptions)`);
      console.log(`✅ users.conversionRate: ${data.users?.conversionRate}`);
      
      console.log(`\n✅ subscriptions.active: ${data.subscriptions?.active}`);
      console.log(`✅ subscriptions.premium: ${data.subscriptions?.premium}`);
      console.log(`✅ subscriptions.trial: ${data.subscriptions?.trial}`);
      console.log(`✅ subscriptions.revenue: ${data.subscriptions?.revenue}`);
      
      console.log(`\n✅ transactions.total: ${data.transactions?.total} (attendu: 18)`);
      console.log(`✅ transactions.today: ${data.transactions?.today}`);
      console.log(`✅ transactions.totalVolume: ${data.transactions?.totalVolume}`);
      console.log(`✅ transactions.averagePerUser: ${data.transactions?.averagePerUser}`);
      
      // Check for business object that frontend expects
      console.log('\n⚠️ Vérification business (attendu par frontend):');
      if (data.business) {
        console.log(`✅ business.totalRevenue: ${data.business?.totalRevenue}`);
      } else {
        console.log('❌ business: NON DÉFINI (le frontend attend stats?.business?.totalRevenue)');
        console.log('   Le frontend utilise: stats?.business?.totalRevenue');
        console.log('   Mais le backend retourne: subscriptions?.revenue');
      }
      
    } catch (error) {
      console.log('❌ Erreur /analytics/dashboard:', error.message);
      if (error.response) {
        console.log('Status:', error.response.status);
        console.log('Data:', error.response.data);
      }
    }
    
    // Also test the counters endpoint
    console.log('\n📡 Test 2: /counters/dashboard (endpoint alternatif)');
    try {
      const countersResponse = await axios.get('http://localhost:3000/api/counters/dashboard', {
        headers: { 'Authorization': `Bearer ${token}` },
        timeout: 15000
      });
      
      console.log('✅ Endpoint /counters/dashboard répond');
      const data = countersResponse.data.data;
      
      console.log('\n📊 Structure retournée:');
      console.log('users:', JSON.stringify(data.users, null, 2));
      console.log('transactions:', JSON.stringify(data.transactions, null, 2));
      
    } catch (error) {
      console.log('❌ Erreur /counters/dashboard:', error.message);
    }
    
    console.log('\n📋 DIAGNOSTIC TERMINÉ');
    
  } catch (error) {
    console.error('❌ Erreur générale:', error.message);
  }
}

testRealDashboardAPI();
