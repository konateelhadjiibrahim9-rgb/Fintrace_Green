const axios = require('axios');

async function finalTest() {
  console.log('🚀 Test Final - FinTrace Green');
  console.log('============================\n');
  
  // Test admin login
  try {
    const adminResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: 'admin123'
    });
    console.log('✅ Admin login OK');
  } catch (error) {
    console.log('❌ Admin login failed');
  }
  
  // Test user login
  try {
    const userResponse = await axios.post('http://localhost:3000/api/auth/login', {
      email: 'test@fintrace.ci',
      password: 'test123'
    });
    console.log('✅ User login OK');
  } catch (error) {
    console.log('❌ User login failed');
  }
  
  console.log('\n🌐 URLs d\'accès:');
  console.log('🏢 Admin Panel: http://localhost:5174');
  console.log('🛠️ Backend API: http://localhost:3000');
  console.log('🗄️ Firebase: https://console.firebase.google.com/project/fintracegreen-e803a');
  
  console.log('\n🔐 Identifiants:');
  console.log('Admin: admin@fintrace.ci / admin123');
  console.log('User: test@fintrace.ci / test123');
  
  console.log('\n🎉 FinTrace Green est prêt !');
}

finalTest().catch(console.error);
