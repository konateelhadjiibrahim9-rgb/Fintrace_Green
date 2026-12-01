const { getAuth } = require("firebase-admin/auth");
const axios = require('axios');

async function resetAllPasswords() {
  try {
    console.log('🔧 RÉINITIALISATION DE TOUS LES MOTS DE PASSE\n');
    console.log('=' .repeat(60));

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Authentification réussie\n');

    // 2. Récupérer tous les utilisateurs
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const users = usersResponse.data.data.users || [];
    console.log(`📊 ${users.length} utilisateurs trouvés\n`);

    // 3. Réinitialiser les mots de passe
    const auth = getAuth();
    const defaultPassword = "FinTrace2026!";
    let successCount = 0;
    let errorCount = 0;

    console.log('🔄 Réinitialisation en cours...');
    
    for (const user of users) {
      try {
        await auth.updateUser(user.uid, {
          password: defaultPassword,
        });
        
        console.log(`✅ ${user.email}: Mot de passe réinitialisé`);
        successCount++;
        
        // Petit délai pour éviter de surcharger Firebase
        await new Promise(resolve => setTimeout(resolve, 100));
        
      } catch (error) {
        console.log(`❌ ${user.email}: Erreur - ${error.message}`);
        errorCount++;
      }
    }

    console.log('\n📊 RÉSULTATS:');
    console.log(`   ✅ Succès: ${successCount} utilisateurs`);
    console.log(`   ❌ Erreurs: ${errorCount} utilisateurs`);
    console.log(`   📊 Total: ${users.length} utilisateurs`);

    console.log('\n🔑 NOUVEAUX MOTS DE PASSE:');
    console.log(`   • Mot de passe par défaut: ${defaultPassword}`);
    console.log('   • Valide pour tous les utilisateurs');
    console.log('   • Changez-les après la première connexion');

    console.log('\n💡 CONSEILS DE SÉCURITÉ:');
    console.log('   • Demandez aux utilisateurs de changer leur mot de passe');
    console.log('   • Utilisez des mots de passe forts');
    console.log('   • Activez l\'authentification à deux facteurs');
    console.log('   • Surveillez les connexions suspectes');

    console.log('\n🏁 Réinitialisation terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

// ATTENTION: Ce script réinitialisera TOUS les mots de passe
// Commentez la ligne suivante si vous ne voulez pas l'exécuter
// resetAllPasswords();

console.log('⚠️  ATTENTION: Ce script va réinitialiser TOUS les mots de passe');
console.log('🔧 Pour exécuter, décommentez la dernière ligne: resetAllPasswords();');
console.log('📝 Nouveau mot de passe par défaut: FinTrace2026!');
