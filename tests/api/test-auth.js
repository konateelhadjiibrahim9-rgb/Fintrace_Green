/**
 * Test d'authentification admin
 */

const API_URL = 'http://localhost:3000/api';

async function testAuth() {
  console.log('='.repeat(60));
  console.log('🔍 TEST AUTHENTIFICATION ADMIN');
  console.log('='.repeat(60));
  
  // Test 1: Health check
  console.log('\n1️⃣ Health Check...');
  try {
    const health = await fetch(`${API_URL}/health`);
    const healthData = await health.json();
    console.log('✅ API Status:', healthData.status);
    console.log('   Version:', healthData.version);
  } catch (e) {
    console.log('❌ API inaccessible:', e.message);
    return;
  }
  
  // Test 2: Login avec credentials
  console.log('\n2️⃣ Test login admin...');
  const credentials = {
    email: 'admin@fintrace.ci',
    password: process.env.ADMIN_DEFAULT_PASSWORD
  };
  
  try {
    const response = await fetch(`${API_URL}/auth/admin/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(credentials)
    });
    
    const data = await response.json();
    
    if (response.ok) {
      console.log('✅ Connexion réussie !');
      console.log('   Token:', data.data?.token?.substring(0, 30) + '...');
      console.log('   Admin:', data.data?.admin?.email);
      
      // Test 3: Accès API protégé
      console.log('\n3️⃣ Test API protégé...');
      const txResponse = await fetch(`${API_URL}/transactions`, {
        headers: { 'Authorization': `Bearer ${data.data.token}` }
      });
      
      if (txResponse.ok) {
        const txData = await txResponse.json();
        const txs = txData.data?.transactions || [];
        console.log(`✅ Transactions récupérées: ${txs.length}`);
        
        if (txs.length > 0) {
          console.log('   Premier titre:', txs[0].title);
          console.log('   Premier montant:', txs[0].amount);
          console.log('   Premier type:', txs[0].accountType);
        }
        
        // Stats
        console.log('\n4️⃣ Test stats...');
        const statsResponse = await fetch(`${API_URL}/transactions/stats`, {
          headers: { 'Authorization': `Bearer ${data.data.token}` }
        });
        
        if (statsResponse.ok) {
          const statsData = await statsResponse.json();
          const stats = statsData.data || {};
          console.log('✅ Stats récupérées:');
          console.log('   Total transactions:', stats.totalTransactions);
          console.log('   Revenus:', stats.totalIncome);
          console.log('   Dépenses:', stats.totalExpense);
          console.log('   Net:', stats.netFlow);
        }
        
      } else {
        console.log('❌ Erreur transactions:', txResponse.status);
      }
      
    } else {
      console.log('❌ Échec connexion:', response.status);
      console.log('   Code:', data.error?.code);
      console.log('   Message:', data.error?.message);
    }
    
  } catch (e) {
    console.log('❌ Erreur:', e.message);
  }
  
  console.log('\n' + '='.repeat(60));
}

testAuth().catch(console.error);
