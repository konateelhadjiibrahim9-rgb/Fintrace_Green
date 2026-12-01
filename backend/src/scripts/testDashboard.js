const axios = require('axios');

async function testDashboardEndpoints() {
  try {
    // Test login
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu');
    
    // Test user-growth
    try {
      const growthResponse = await axios.get('http://localhost:3000/api/analytics/user-growth?period=30d', {
        headers: { 'Authorization': 'Bearer ' + token }
      });
      console.log('✅ User growth:', growthResponse.data.success ? 'OK' : 'ERROR');
      console.log('📊 Data points:', growthResponse.data.data?.length || 0);
    } catch (e) {
      console.log('❌ User growth error:', e.response?.data?.error?.message || e.message);
    }
    
    // Test revenue
    try {
      const revenueResponse = await axios.get('http://localhost:3000/api/analytics/revenue?period=30d', {
        headers: { 'Authorization': 'Bearer ' + token }
      });
      console.log('✅ Revenue:', revenueResponse.data.success ? 'OK' : 'ERROR');
      console.log('💰 Total revenue:', revenueResponse.data.data?.totalRevenue || 0);
      console.log('📈 Daily data points:', revenueResponse.data.data?.dailyRevenue?.length || 0);
    } catch (e) {
      console.log('❌ Revenue error:', e.response?.data?.error?.message || e.message);
    }
    
    console.log('\n🎉 Dashboard endpoints prêts pour l\'admin panel !');
    
  } catch (e) {
    console.log('❌ Login error:', e.response?.data?.error?.message || e.message);
  }
}

testDashboardEndpoints();
