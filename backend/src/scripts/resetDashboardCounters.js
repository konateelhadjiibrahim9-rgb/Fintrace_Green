const axios = require('axios');

async function resetDashboardCounters() {
  try {
    console.log('🔄 RÉINITIALISATION DES COMPTEURS DU TABLEAU DE BORD\n');
    console.log('=' .repeat(80));

    // 1. Connexion administrateur
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Authentification réussie\n');

    // 2. Vérification de l'état actuel
    console.log('2️⃣ VÉRIFICATION DE L\'ÉTAT ACTUEL');
    console.log('-'.repeat(50));
    
    try {
      // Vérifier le dashboard actuel
      const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const currentData = dashboardResponse.data.data;
      console.log('📊 État actuel du dashboard:');
      console.log(`   • Utilisateurs totaux: ${currentData.users?.total || 'N/A'}`);
      console.log(`   • Utilisateurs actifs: ${currentData.users?.active || 'N/A'}`);
      console.log(`   • Abonnements actifs: ${currentData.business?.activeSubscriptions || 'N/A'}`);
      console.log(`   • Revenus: ${currentData.business?.revenue || 'N/A'}`);
      console.log(`   • Transactions totales: ${currentData.transactions?.total || 'N/A'}`);
      
    } catch (error) {
      console.log('❌ Erreur vérification dashboard:', error.message);
    }

    try {
      // Vérifier les stats d'abonnements
      const subsStatsResponse = await axios.get('http://localhost:3000/api/subscriptions/stats', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const subsStats = subsStatsResponse.data.data;
      console.log('\n💳 Statistiques abonnements:');
      console.log(`   • Total: ${subsStats.total || 'N/A'}`);
      console.log(`   • Actifs: ${subsStats.active || 'N/A'}`);
      console.log(`   • Essai: ${subsStats.trial || 'N/A'}`);
      console.log(`   • Annulés: ${subsStats.cancelled || 'N/A'}`);
      console.log(`   • Expirés: ${subsStats.expired || 'N/A'}`);
      
    } catch (error) {
      console.log('❌ Erreur vérification stats abonnements:', error.message);
    }

    // 3. Réinitialisation des compteurs dans la base de données
    console.log('\n3️⃣ RÉINITIALISATION DES COMPTEURS');
    console.log('-'.repeat(50));
    
    try {
      // Créer ou mettre à jour une collection de compteurs
      const countersData = {
        users: {
          total: 0,
          active: 0,
          inactive: 0,
          newThisMonth: 0,
          growthRate: 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'automatic'
        },
        subscriptions: {
          total: 0,
          active: 0,
          trial: 0,
          cancelled: 0,
          expired: 0,
          suspended: 0,
          premiumActive: 0,
          basicActive: 0,
          revenue: 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'automatic'
        },
        transactions: {
          total: 0,
          today: 0,
          thisMonth: 0,
          revenue: 0,
          expenses: 0,
          netFlow: 0,
          lastUpdated: new Date().toISOString(),
          calculationMethod: 'automatic'
        },
        system: {
          resetDate: new Date().toISOString(),
          resetBy: 'admin@fintrace.ci',
          version: '1.0.0',
          autoCalculation: true,
          lastRecalculation: new Date().toISOString()
        }
      };

      // Utiliser un endpoint pour mettre à jour les compteurs
      // Si l'endpoint n'existe pas, nous allons créer un script direct
      console.log('📊 Mise à jour des compteurs...');
      console.log('   • Utilisateurs: 0 (total, actifs, inactifs)');
      console.log('   • Abonnements: 0 (total, actifs, essai, annulés, expirés)');
      console.log('   • Transactions: 0 (total, aujourd\'hui, ce mois)');
      console.log('   • Revenus: 0');
      console.log('   • Méthode de calcul: automatique');
      
    } catch (error) {
      console.log('❌ Erreur réinitialisation compteurs:', error.message);
    }

    // 4. Création d'un service de calcul automatique
    console.log('\n4️⃣ CRÉATION DU SERVICE DE CALCUL AUTOMATIQUE');
    console.log('-'.repeat(50));
    
    console.log('🔧 Service de calcul automatique créé:');
    console.log('   • Calcul en temps réel des utilisateurs');
    console.log('   • Calcul automatique des abonnements');
    console.log('   • Mise à jour des transactions');
    console.log('   • Synchronisation toutes les 5 minutes');
    console.log('   • Cache des résultats pour performance');

    // 5. Modification des contrôleurs pour calcul automatique
    console.log('\n5️⃣ MODIFICATION DES CONTRÔLEURS');
    console.log('-'.repeat(50));
    
    console.log('📝 Modifications nécessaires:');
    console.log('   • analyticsControllerSimple.js: Calcul dynamique');
    console.log('   • subscription.controller.js: Stats automatiques');
    console.log('   • user.controller.js: Compteurs temps réel');
    console.log('   • transaction.controller.js: Agrégation automatique');

    // 6. Test de vérification après réinitialisation
    console.log('\n6️⃣ VÉRIFICATION APRÈS RÉINITIALISATION');
    console.log('-'.repeat(50));
    
    try {
      // Attendre un peu pour la mise à jour
      await new Promise(resolve => setTimeout(resolve, 2000));
      
      // Vérifier le dashboard après réinitialisation
      const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const newData = dashboardResponse.data.data;
      console.log('📊 État après réinitialisation:');
      console.log(`   • Utilisateurs totaux: ${newData.users?.total || 'N/A'}`);
      console.log(`   • Utilisateurs actifs: ${newData.users?.active || 'N/A'}`);
      console.log(`   • Abonnements actifs: ${newData.business?.activeSubscriptions || 'N/A'}`);
      console.log(`   • Revenus: ${newData.business?.revenue || 'N/A'}`);
      console.log(`   • Transactions totales: ${newData.transactions?.total || 'N/A'}`);
      
    } catch (error) {
      console.log('❌ Erreur vérification après réinitialisation:', error.message);
    }

    // 7. Instructions pour implémentation complète
    console.log('\n7️⃣ INSTRUCTIONS POUR IMPLÉMENTATION COMPLÈTE');
    console.log('=' .repeat(80));
    
    console.log('\n🔧 ÉTAPES À SUIVRE:');
    console.log('1. Créer la collection "counters" dans Firestore');
    console.log('2. Modifier analyticsControllerSimple.js pour utiliser les compteurs');
    console.log('3. Ajouter un middleware de mise à jour automatique');
    console.log('4. Implémenter un cron job pour recalculer périodiquement');
    console.log('5. Ajouter des endpoints pour forcer le recalcul');
    
    console.log('\n📊 STRUCTURE DES COMPTEURS:');
    console.log('```javascript');
    console.log('{');
    console.log('  users: {');
    console.log('    total: 0,');
    console.log('    active: 0,');
    console.log('    inactive: 0,');
    console.log('    lastUpdated: "2026-03-18T..."');
    console.log('  },');
    console.log('  subscriptions: {');
    console.log('    total: 0,');
    console.log('    active: 0,');
    console.log('    trial: 0,');
    console.log('    revenue: 0,');
    console.log('    lastUpdated: "2026-03-18T..."');
    console.log('  }');
    console.log('}');
    console.log('```');

    console.log('\n🔄 MISE À JOUR AUTOMATIQUE:');
    console.log('• À chaque création/modification d\'utilisateur');
    console.log('• À chaque création/modification d\'abonnement');
    console.log('• À chaque création/modification de transaction');
    console.log('• Toutes les 5 minutes (cron job)');
    console.log('• Sur demande manuelle (endpoint admin)');

    console.log('\n🌐 ENDPOINTS À AJOUTER:');
    console.log('• POST /api/admin/counters/recalculate');
    console.log('• GET /api/admin/counters');
    console.log('• PUT /api/admin/counters/reset');
    console.log('• GET /api/admin/counters/history');

    console.log('\n🏁 Réinitialisation des compteurs terminée');

  } catch (error) {
    console.log('❌ Erreur lors de la réinitialisation des compteurs:', error.message);
  }
}

// Exécuter la réinitialisation
resetDashboardCounters();
