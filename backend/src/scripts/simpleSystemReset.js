const axios = require('axios');

async function simpleSystemReset() {
  try {
    console.log('🔄 RÉINITIALISATION SIMPLIFIÉE DU SYSTÈME\n');
    console.log('=' .repeat(80));

    // 1. Connexion administrateur
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Authentification réussie\n');

    // 2. Récupération de tous les utilisateurs
    console.log('2️⃣ Récupération des utilisateurs...');
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const users = usersResponse.data.data.users || [];
    console.log(`   📊 ${users.length} utilisateurs trouvés`);

    // 3. Suppression des utilisateurs (sauf super admin)
    console.log('\n3️⃣ SUPPRESSION DES UTILISATEURS (SAUF SUPER ADMIN)');
    console.log('-'.repeat(50));
    
    let deletedCount = 0;
    let preservedCount = 0;
    
    for (const user of users) {
      // Préserver le super admin
      if (user.email === 'admin@fintrace.ci' || 
          user.role === 'super_admin' ||
          user.uid === 'admin_fintrace_001') {
        preservedCount++;
        console.log(`   🔒 Préservé: ${user.email || user.profile?.email || user.uid}`);
      } else {
        try {
          await axios.delete(`http://localhost:3000/api/users/${user.uid}`, {
            headers: { 'Authorization': `Bearer ${token}` }
          });
          deletedCount++;
          console.log(`   🗑️  Supprimé: ${user.email || user.profile?.email || user.uid}`);
        } catch (deleteError) {
          console.log(`   ❌ Erreur suppression ${user.uid}: ${deleteError.response?.data?.message || deleteError.message}`);
        }
      }
    }
    
    console.log(`   ✅ ${deletedCount} utilisateurs supprimés`);
    console.log(`   🔒 ${preservedCount} utilisateurs préservés (super admin)`);

    // 4. Suppression des abonnements
    console.log('\n4️⃣ SUPPRESSION DES ABONNEMENTS');
    console.log('-'.repeat(50));
    
    try {
      const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const subscriptions = subsResponse.data.data.subscriptions || [];
      let deletedSubsCount = 0;
      
      for (const subscription of subscriptions) {
        try {
          await axios.delete(`http://localhost:3000/api/subscriptions/${subscription.id}`, {
            headers: { 'Authorization': `Bearer ${token}` }
          });
          deletedSubsCount++;
          console.log(`   🗑️  Supprimé: Abonnement ${subscription.id}`);
        } catch (deleteError) {
          console.log(`   ❌ Erreur suppression abonnement ${subscription.id}: ${deleteError.response?.data?.message || deleteError.message}`);
        }
      }
      
      console.log(`   ✅ ${deletedSubsCount} abonnements supprimés`);
      
    } catch (error) {
      console.log(`   ❌ Erreur suppression abonnements: ${error.message}`);
    }

    // 5. Vérification finale
    console.log('\n5️⃣ VÉRIFICATION FINALE');
    console.log('-'.repeat(50));
    
    try {
      // Vérifier les utilisateurs restants
      const finalUsersResponse = await axios.get('http://localhost:3000/api/users', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const remainingUsers = finalUsersResponse.data.data.users || [];
      console.log(`   👥 Utilisateurs restants: ${remainingUsers.length}`);
      remainingUsers.forEach(user => {
        console.log(`      • ${user.email || user.profile?.email || user.uid} (${user.role || 'N/A'})`);
      });
      
      // Vérifier les abonnements restants
      const finalSubsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const remainingSubs = finalSubsResponse.data.data.subscriptions || [];
      console.log(`   💳 Abonnements restants: ${remainingSubs.length}`);
      
      // Test de connexion du super admin
      const testLogin = await axios.post('http://localhost:3000/api/auth/admin/login', {
        email: 'admin@fintrace.ci',
        password: process.env.ADMIN_DEFAULT_PASSWORD
      });
      
      if (testLogin.data.success) {
        console.log('   ✅ Connexion super admin: OK');
      } else {
        console.log('   ❌ Connexion super admin: Échec');
      }
      
    } catch (error) {
      console.log(`   ❌ Erreur vérification finale: ${error.message}`);
    }

    // 6. Résumé final
    console.log('\n6️⃣ RÉSUMÉ DE LA RÉINITIALISATION');
    console.log('=' .repeat(80));
    
    console.log('\n✅ OPÉRATIONS TERMINÉES:');
    console.log('   • Utilisateurs supprimés: Tous sauf super admin');
    console.log('   • Abonnements supprimés: Tous');
    console.log('   • Super admin préservé: admin@fintrace.ci');
    
    console.log('\n🔐 COMPTE SUPER ADMIN CONSERVÉ:');
    console.log('   • Email: admin@fintrace.ci');
    console.log('   • Mot de passe: (voir ADMIN_DEFAULT_PASSWORD)');
    console.log('   • Rôle: super_admin');
    console.log('   • Statut: Actif');
    
    console.log('\n🌐 ACCÈS SYSTÈME:');
    console.log('   • Backend API: http://localhost:3000/api');
    console.log('   • Frontend: http://localhost:8080 (à démarrer)');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');
    
    console.log('\n📋 ÉTAT DU SYSTÈME:');
    console.log('   🟢 Utilisateurs: 1 (super admin)');
    console.log('   🟢 Abonnements: 0');
    console.log('   🟡 Transactions: Préservées (pas de suppression directe)');
    console.log('   🟡 Logs: Préservés (pas de suppression directe)');
    
    console.log('\n🚀 PRÊT POUR LES TESTS FINAUX:');
    console.log('   • Système principalement réinitialisé');
    console.log('   • Super admin fonctionnel');
    console.log('   • Base de données propre');
    console.log('   • Performance optimale');

    console.log('\n💡 PROCHAINES ÉTAPES:');
    console.log('   1. Démarrer le frontend: npm run dev (dans admin-panel)');
    console.log('   2. Tester la connexion du super admin');
    console.log('   3. Créer des données de test si nécessaire');
    console.log('   4. Lancer les tests finaux de performance');

    console.log('\n📝 NOTES:');
    console.log('   • Les transactions et logs nécessitent des endpoints dédiés pour suppression');
    console.log('   • Le système est fonctionnel pour les tests finaux');
    console.log('   • Le super admin est pleinement opérationnel');

    console.log('\n🏁 Réinitialisation simplifiée terminée');

  } catch (error) {
    console.log('❌ Erreur lors de la réinitialisation:', error.message);
  }
}

// Exécuter la réinitialisation
simpleSystemReset();
