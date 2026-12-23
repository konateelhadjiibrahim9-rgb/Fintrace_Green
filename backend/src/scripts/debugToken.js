const axios = require('axios');
const jwt = require('jsonwebtoken');

async function debugToken() {
  try {
    console.log('🔍 Debug du token JWT...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Décoder le token JWT
    console.log('2️⃣ Décodage du token...');
    try {
      const jwtSecret = process.env.JWT_SECRET || 'fintrace-dev-secret-key-change-in-production-2026';
      const decoded = jwt.verify(token, jwtSecret);
      
      console.log('✅ Token JWT décodé:');
      console.log('📋 Contenu du token:');
      console.log(`   UID: ${decoded.uid}`);
      console.log(`   Email: ${decoded.email}`);
      console.log(`   Role: ${decoded.role}`);
      console.log(`   isAdmin: ${decoded.role === 'admin' || decoded.role === 'superadmin'}`);
      console.log(`   Timestamp: ${new Date(decoded.iat * 1000).toISOString()}`);
      console.log(`   Expires: ${new Date(decoded.exp * 1000).toISOString()}`);
      
      // 3. Vérifier si le token serait accepté par requireAdmin
      console.log('\n3️⃣ Simulation du middleware requireAdmin...');
      const isAdmin = decoded.role === 'admin' || decoded.role === 'superadmin';
      console.log(`   isAdmin calculé: ${isAdmin}`);
      console.log(`   Condition requireAdmin: ${isAdmin ? '✅ PASS' : '❌ FAIL'}`);
      
    } catch (jwtError) {
      console.log('❌ Erreur décodage JWT:', jwtError.message);
    }

    console.log('\n🎉 Debug terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

debugToken();
