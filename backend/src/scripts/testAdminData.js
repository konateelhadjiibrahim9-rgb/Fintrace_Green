const axios = require('axios');

async function testAdminData() {
  try {
    console.log('🔍 Test des données admin...');
    
    // 1. Test de connexion admin
    console.log('\n1️⃣ Test connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: 'FinTrace@Admin2026!'
    });
    
    if (loginResponse.data.success) {
      console.log('✅ Connexion admin réussie');
      const token = loginResponse.data.data.token;
      console.log('🔑 Token obtenu:', token.substring(0, 20) + '...');
      
      // 2. Test analytics avec token
      console.log('\n2️⃣ Test analytics avec token...');
      try {
        const analyticsResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json'
          }
        });
        
        console.log('✅ Analytics response:', JSON.stringify(analyticsResponse.data, null, 2));
        
      } catch (analyticsError) {
        console.log('❌ Analytics error:', analyticsError.response?.data || analyticsError.message);
        
        // 3. Test analytics sans auth (endpoint de test)
        console.log('\n3️⃣ Test analytics sans auth...');
        try {
          const testResponse = await axios.get('http://localhost:3000/api/analytics-test/dashboard');
          console.log('✅ Analytics test response:', JSON.stringify(testResponse.data, null, 2));
        } catch (testError) {
          console.log('❌ Analytics test error:', testError.response?.data || testError.message);
        }
      }
      
      // 4. Test utilisateurs
      console.log('\n4️⃣ Test utilisateurs...');
      try {
        const usersResponse = await axios.get('http://localhost:3000/api/users', {
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json'
          }
        });
        console.log('✅ Users response:', JSON.stringify(usersResponse.data, null, 2));
      } catch (usersError) {
        console.log('❌ Users error:', usersError.response?.data || usersError.message);
      }
      
      // 5. Test transactions
      console.log('\n5️⃣ Test transactions...');
      try {
        const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json'
          }
        });
        console.log('✅ Transactions response:', JSON.stringify(transactionsResponse.data, null, 2));
      } catch (transactionsError) {
        console.log('❌ Transactions error:', transactionsError.response?.data || transactionsError.message);
      }
      
    } else {
      console.log('❌ Connexion admin échouée:', loginResponse.data);
    }
    
  } catch (error) {
    console.error('❌ Erreur générale:', error.response?.data || error.message);
  }
}

testAdminData();
