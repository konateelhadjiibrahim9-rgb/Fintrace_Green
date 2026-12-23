const axios = require('axios');

async function testUsersEndpoint() {
  try {
    console.log('🔍 Test de l\'endpoint /api/users...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Test de l'endpoint users
    console.log('2️⃣ Test de /api/users...');
    try {
      const usersResponse = await axios.get('http://localhost:3000/api/users', {
        headers: { 'Authorization': `Bearer ${token}` },
        params: { page: 1, limit: 20 }
      });
      
      console.log('✅ Endpoint users accessible');
      console.log('📊 Réponse:', JSON.stringify(usersResponse.data, null, 2));
      
      if (usersResponse.data.success && usersResponse.data.data) {
        const { users, pagination } = usersResponse.data.data;
        console.log(`\n👥 Utilisateurs trouvés: ${users.length}`);
        console.log(`📄 Pagination: page ${pagination.page}/${pagination.totalPages} (${pagination.total} total)`);
        
        if (users.length > 0) {
          console.log('\n📋 Premier utilisateur:');
          console.log(`   UID: ${users[0].uid}`);
          console.log(`   Nom: ${users[0].fullName || 'Non défini'}`);
          console.log(`   Email: ${users[0].email || 'Non défini'}`);
          console.log(`   Statut: ${users[0].status || 'Non défini'}`);
          console.log(`   Abonnement: ${users[0].subscription || 'Non défini'}`);
          console.log(`   Créé le: ${users[0].createdAt || 'Non défini'}`);
        }
      }
      
    } catch (error) {
      console.log('❌ Erreur endpoint users:');
      if (error.response) {
        console.log(`   Status: ${error.response.status}`);
        console.log(`   Message: ${error.response.data?.error?.message || error.response.data?.message}`);
        console.log(`   Code: ${error.response.data?.error?.code}`);
      } else {
        console.log(`   Erreur: ${error.message}`);
      }
    }

    // 3. Test sans token (devrait échouer)
    console.log('\n3️⃣ Test sans token (devrait échouer)...');
    try {
      const noTokenResponse = await axios.get('http://localhost:3000/api/users');
      console.log('❌ ERREUR: Endpoint accessible sans token!');
    } catch (error) {
      if (error.response?.status === 401) {
        console.log('✅ Sécurité OK: Endpoint protégé (401)');
      } else {
        console.log('⚠️  Erreur inattendue:', error.response?.status);
      }
    }

    // 4. Test avec token invalide
    console.log('\n4️⃣ Test avec token invalide...');
    try {
      const invalidTokenResponse = await axios.get('http://localhost:3000/api/users', {
        headers: { 'Authorization': 'Bearer invalid_token' }
      });
      console.log('❌ ERREUR: Endpoint accessible avec token invalide!');
    } catch (error) {
      if (error.response?.status === 401) {
        console.log('✅ Sécurité OK: Token invalide rejeté (401)');
      } else {
        console.log('⚠️  Erreur inattendue:', error.response?.status);
      }
    }

    console.log('\n🎉 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testUsersEndpoint();
