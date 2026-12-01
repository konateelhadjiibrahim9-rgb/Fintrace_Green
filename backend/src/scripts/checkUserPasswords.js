const axios = require('axios');

async function checkUserPasswords() {
  try {
    console.log('🔍 VÉRIFICATION DES INFORMATIONS DE MOTS DE PASSE\n');
    console.log('=' .repeat(60));

    // 1. Login admin
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer tous les utilisateurs
    console.log('2️⃣ Récupération des utilisateurs...');
    
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const users = usersResponse.data.data.users || [];
    console.log(`📊 Nombre d'utilisateurs: ${users.length}\n`);

    // 3. Afficher les informations de mots de passe disponibles
    console.log('3️⃣ INFORMATIONS DE MOTS DE PASSE');
    console.log('=' .repeat(60));
    
    console.log('\n🔐 POLITIQUE DE SÉCURITÉ DES MOTS DE PASSE:');
    console.log('   • Les mots de passe ne sont JAMAIS stockés en clair');
    console.log('   • Utilisation de Firebase Authentication (hashage sécurisé)');
    console.log('   • Seuls les tokens d\'authentification sont accessibles');
    console.log('   • Les mots de passe ne peuvent pas être récupérés (sécurité)\n');

    console.log('📋 UTILISATEURS AVEC MOTS DE PASSE CONNUS (TEST):');
    console.log('-'.repeat(50));
    
    // Afficher les utilisateurs de test avec mots de passe connus
    const testUsers = [
      { email: 'admin@fintrace.ci', password: process.env.ADMIN_DEFAULT_PASSWORD, role: 'Super Admin' },
      { email: 'test@fintrace.ci', password: 'TestUser123!', role: 'Test User' },
      { email: 'test.admin@fintrace.ci', password: 'TestAdmin123!', role: 'Test Admin' }
    ];
    
    testUsers.forEach((user, index) => {
      const foundUser = users.find(u => u.email === user.email);
      if (foundUser) {
        console.log(`${index + 1}. ${user.email}`);
        console.log(`   • Rôle: ${user.role}`);
        console.log(`   • Mot de passe: ${user.password}`);
        console.log(`   • Statut: ${foundUser.isActive !== false ? 'Actif' : 'Inactif'}`);
        console.log(`   • ID: ${foundUser.uid}`);
        console.log('');
      }
    });

    console.log('📊 TOUS LES UTILISATEURS (sans mots de passe):');
    console.log('-'.repeat(50));
    
    users.forEach((user, index) => {
      console.log(`${index + 1}. ${user.email || user.profile?.email}`);
      console.log(`   • ID: ${user.uid || user.id}`);
      console.log(`   • Rôle: ${user.role || 'user'}`);
      console.log(`   • isAdmin: ${user.isAdmin || false}`);
      console.log(`   • Statut: ${user.isActive !== false ? 'Actif' : 'Inactif'}`);
      console.log(`   • Segment: ${user.segmentation?.segment || 'non-défini'}`);
      console.log(`   • Mot de passe: [SECURISÉ - NON ACCESSIBLE]`);
      console.log('');
    });

    // 4. Instructions pour réinitialiser les mots de passe
    console.log('4️⃣ COMMENT RÉINITIALISER LES MOTS DE PASSE');
    console.log('=' .repeat(60));
    
    console.log('\n🔧 MÉTHODE 1: VIA FIREBASE CONSOLE');
    console.log('   1. Allez sur https://console.firebase.google.com');
    console.log('   2. Sélectionnez votre projet');
    console.log('   3. Allez dans "Authentication" → "Users"');
    console.log('   4. Trouvez l\'utilisateur et cliquez sur "Reset password"');
    console.log('   5. Entrez le nouveau mot de passe');
    
    console.log('\n🔧 MÉTHODE 2: VIA API DE RÉINITIALISATION');
    console.log('   1. Utilisez l\'endpoint /api/auth/forgot-password');
    console.log('   2. Envoyez l\'email de l\'utilisateur');
    console.log('   3. L\'utilisateur recevra un email de réinitialisation');
    
    console.log('\n🔧 MÉTHODE 3: VIA BACKEND (ADMIN)');
    console.log('   1. Utilisez Firebase Admin SDK');
    console.log('   2. Appelez auth.updateUser(uid, { password: "newPassword" })');
    console.log('   3. Le mot de passe sera mis à jour directement');
    
    // 5. Script de réinitialisation de masse
    console.log('\n5️⃣ SCRIPT DE RÉINITIALISATION DE MASSE');
    console.log('=' .repeat(60));
    
    console.log('\n📝 EXEMPLE DE SCRIPT DE RÉINITIALISATION:');
    console.log('```javascript');
    console.log('const { getAuth } = require("firebase-admin/auth");');
    console.log('const auth = getAuth();');
    console.log('');
    console.log('// Réinitialiser le mot de passe d\'un utilisateur');
    console.log('async function resetUserPassword(uid, newPassword) {');
    console.log('  try {');
    console.log('    await auth.updateUser(uid, {');
    console.log('      password: newPassword,');
    console.log('    });');
    console.log('    console.log("Mot de passe réinitialisé avec succès");');
    console.log('  } catch (error) {');
    console.log('    console.error("Erreur:", error.message);');
    console.log('  }');
    console.log('}');
    console.log('');
    console.log('// Réinitialiser tous les utilisateurs avec un mot de passe par défaut');
    console.log('const defaultPassword = "FinTrace2026!";');
    console.log('users.forEach(user => {');
    console.log('  resetUserPassword(user.uid, defaultPassword);');
    console.log('});');
    console.log('```');

    // 6. Vérification des comptes de test
    console.log('\n6️⃣ VÉRIFICATION DES COMPTES DE TEST');
    console.log('=' .repeat(60));
    
    console.log('\n🧪 TESTS DE CONNEXION:');
    
    for (const testUser of testUsers) {
      try {
        console.log(`\n🔍 Test: ${testUser.email}`);
        const testLogin = await axios.post('http://localhost:3000/api/auth/login', {
          email: testUser.email,
          password: testUser.password
        });
        
        if (testLogin.data.success) {
          console.log(`   ✅ Connexion réussie`);
          console.log(`   • Rôle: ${testLogin.data.data.user?.role || 'N/A'}`);
          console.log(`   • Token: ${testLogin.data.data.token.substring(0, 20)}...`);
        } else {
          console.log(`   ❌ Échec de connexion`);
        }
      } catch (error) {
        console.log(`   ❌ Erreur de connexion: ${error.response?.data?.message || error.message}`);
      }
    }

    console.log('\n🏁 Vérification terminée');
    console.log('\n💡 CONSEILS DE SÉCURITÉ:');
    console.log('   • Utilisez des mots de passe forts');
    console.log('   • Changez les mots de passe par défaut');
    console.log('   • Activez l\'authentification à deux facteurs');
    console.log('   • Utilisez des mots de passe uniques par utilisateur');
    console.log('   • Évitez de partager les mots de passe');

  } catch (error) {
    console.log('❌ Erreur lors de la vérification:', error.message);
  }
}

checkUserPasswords();
