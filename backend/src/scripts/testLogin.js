const axios = require('axios');

async function testAdminLogin() {
  try {
    console.log('🔐 Test de connexion admin...');
    
    const loginData = {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    };
    
    const response = await axios.post('http://localhost:3000/api/auth/admin/login', loginData, {
      headers: {
        'Content-Type': 'application/json'
      }
    });
    
    console.log('✅ Connexion admin réussie !');
    console.log('📧 Email:', loginData.email);
    console.log('🔑 Token:', response.data.token ? 'Généré' : 'Non généré');
    console.log('👤 User:', response.data.user ? 'Trouvé' : 'Non trouvé');
    
    if (response.data.token) {
      console.log('\n🌐 URLs d\'accès:');
      console.log('   📱 Frontend: http://localhost:3000');
      console.log('   🏢 Admin Panel: http://localhost:5173');
      console.log('   🔗 API: http://localhost:3000/api');
      
      console.log('\n📋 Utilisez ces identifiants pour vous connecter:');
      console.log('   📧 Email: admin@fintrace.ci');
      console.log('   🔑 Mot de passe: (voir ADMIN_DEFAULT_PASSWORD)');
    }
    
  } catch (error) {
    console.error('❌ Erreur de connexion:', error.response?.data || error.message);
    
    if (error.response?.status === 401) {
      console.log('\n🔧 Solutions possibles:');
      console.log('   1. Vérifier que le backend est démarré (port 3000)');
      console.log('   2. Vérifier que l\'admin a été créé dans la base de données');
      console.log('   3. Vérifier les identifiants dans la base de données');
    }
  }
}

async function testUserLogin() {
  try {
    console.log('\n👤 Test de connexion utilisateur...');
    
    const loginData = {
      email: 'test@fintrace.ci',
      password: 'test123'
    };
    
    const response = await axios.post('http://localhost:3000/api/auth/login', loginData, {
      headers: {
        'Content-Type': 'application/json'
      }
    });
    
    console.log('✅ Connexion utilisateur réussie !');
    console.log('📧 Email:', loginData.email);
    console.log('🔑 Token:', response.data.token ? 'Généré' : 'Non généré');
    console.log('👤 User:', response.data.user ? 'Trouvé' : 'Non trouvé');
    
  } catch (error) {
    console.error('❌ Erreur de connexion utilisateur:', error.response?.data || error.message);
  }
}

async function main() {
  console.log('🚀 Test de connexion - FinTrace Green');
  console.log('===================================\n');
  
  await testAdminLogin();
  await testUserLogin();
  
  console.log('\n🌱 Tests terminés !');
  console.log('📊 État des services:');
  console.log('   🛠️ Backend: http://localhost:3000');
  console.log('   🏢 Admin Panel: http://localhost:5173');
  console.log('   🗄️ Firebase: https://console.firebase.google.com/project/fintracegreen-e803a');
}

if (require.main === module) {
  main().catch(console.error);
}

module.exports = { testAdminLogin, testUserLogin, main };
