require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function checkDataIncoherence() {
  try {
    console.log('🔍 Vérification des incohérences de données...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Récupérer les données des collections
    const [usersSnapshot, subscriptionsSnapshot, countersSnapshot] = await Promise.all([
      db.collection('users').get(),
      db.collection('subscriptions').get(),
      db.collection('counters').doc('current').get()
    ]);
    
    const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    const subscriptions = subscriptionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    const counters = countersSnapshot.exists ? countersSnapshot.data() : null;
    
    console.log('\n📊 ANALYSE DES DONNÉES:');
    console.log('='.repeat(50));
    
    // Analyse des utilisateurs
    console.log('\n👥 UTILISATEURS:');
    console.log(`  Total dans collection: ${users.length}`);
    
    const activeUsers = users.filter(user => user.isActive !== false);
    console.log(`  Utilisateurs actifs: ${activeUsers.length}`);
    
    // Analyse des abonnements
    console.log('\n💳 ABONNEMENTS:');
    console.log(`  Total dans collection: ${subscriptions.length}`);
    
    const activeSubscriptions = subscriptions.filter(sub => sub.status === 'active');
    console.log(`  Abonnements actifs: ${activeSubscriptions.length}`);
    
    // Vérification des compteurs
    console.log('\n📈 COMPTEURS DU DASHBOARD:');
    if (counters) {
      console.log(`  Utilisateurs (counters): ${counters.users?.total || 0}`);
      console.log(`  Abonnements (counters): ${counters.subscriptions?.total || 0}`);
      console.log(`  Dernière mise à jour: ${counters.system?.lastRecalculation || 'Jamais'}`);
    } else {
      console.log('  ❌ Aucun compteur trouvé');
    }
    
    // Détection des incohérences
    console.log('\n🚨 INCOHÉRENCES DÉTECTÉES:');
    console.log('='.repeat(50));
    
    let hasIncoherence = false;
    
    // Incohérence 1: Utilisateurs vs Compteurs
    if (counters && counters.users) {
      const counterUsers = counters.users.total || 0;
      if (counterUsers !== users.length) {
        console.log(`❌ INCOHÉRENCE UTILISATEURS:`);
        console.log(`   Collection users: ${users.length}`);
        console.log(`   Compteurs: ${counterUsers}`);
        console.log(`   Différence: ${Math.abs(users.length - counterUsers)}`);
        hasIncoherence = true;
      }
    }
    
    // Incohérence 2: Abonnements vs Compteurs
    if (counters && counters.subscriptions) {
      const counterSubs = counters.subscriptions.total || 0;
      if (counterSubs !== subscriptions.length) {
        console.log(`❌ INCOHÉRENCE ABONNEMENTS:`);
        console.log(`   Collection subscriptions: ${subscriptions.length}`);
        console.log(`   Compteurs: ${counterSubs}`);
        console.log(`   Différence: ${Math.abs(subscriptions.length - counterSubs)}`);
        hasIncoherence = true;
      }
    }
    
    // Incohérence 3: Abonnements orphelins (sans utilisateur associé)
    const orphanedSubscriptions = subscriptions.filter(sub => {
      const hasUser = users.some(user => user.id === sub.userId);
      return !hasUser && sub.userId;
    });
    
    if (orphanedSubscriptions.length > 0) {
      console.log(`❌ INCOHÉRENCE ABONNEMENTS ORPHELINS:`);
      console.log(`   Nombre: ${orphanedSubscriptions.length}`);
      orphanedSubscriptions.forEach(sub => {
        console.log(`   - Abonnement ${sub.id} (userId: ${sub.userId}) sans utilisateur correspondant`);
      });
      hasIncoherence = true;
    }
    
    if (!hasIncoherence) {
      console.log('✅ Aucune incohérence détectée');
    }
    
    // Recommandations
    console.log('\n💡 RECOMMANDATIONS:');
    console.log('='.repeat(50));
    
    if (hasIncoherence) {
      console.log('1. 🔄 Exécuter le recalcul des compteurs:');
      console.log('   POST /api/counters/recalculate');
      console.log('2. 🔄 Vérifier la synchronisation des collections');
      console.log('3. 🔍 Auditer les données orphelines');
    } else {
      console.log('✅ Les données semblent cohérentes');
      console.log('🔄 Continuer la surveillance régulière');
    }
    
    console.log('\n📋 RAPPORT TERMINÉ');
    
  } catch (error) {
    console.error('❌ Erreur lors de la vérification:', error.message);
  }
}

checkDataIncoherence();
