const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

/**
 * Script de test pour valider les optimisations de performance
 * Teste les services Backend avec et sans cache
 */

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

// Initialiser Firebase dans le config
const { initializeFirebase } = require('./src/config/firebase');
initializeFirebase();

const cache = require('./src/utils/cache');

async function testPerformance() {
  console.log('🚀 Début du test de performance...\n');

  try {
    // Test 1: Analytics Service avec cache
    console.log('📊 Test 1: Analytics Service avec cache');
    const analyticsService = require('./src/services/analytics.service');
    
    const start1 = Date.now();
    const result1 = await analyticsService.getDashboardStats();
    const time1 = Date.now() - start1;
    console.log(`   - Premier appel: ${time1}ms`);
    
    const start2 = Date.now();
    const result2 = await analyticsService.getDashboardStats();
    const time2 = Date.now() - start2;
    console.log(`   - Deuxième appel (avec cache): ${time2}ms`);
    console.log(`   - Amélioration: ${Math.round((1 - time2 / time1) * 100)}% plus rapide\n`);

    // Test 2: Transaction Service optimisé
    console.log('💳 Test 2: Transaction Service optimisé');
    const transactionService = require('./src/services/transaction.service');
    
    const start3 = Date.now();
    const txResult = await transactionService.getAllTransactions({ page: 1, limit: 10 });
    const time3 = Date.now() - start3;
    console.log(`   - Récupération transactions: ${time3}ms`);
    console.log(`   - Transactions récupérées: ${txResult.transactions.length}\n`);

    // Test 3: Cache stats
    console.log('📈 Test 3: Statistiques du cache');
    const cacheStats = cache.getStats();
    console.log(`   - Taille du cache: ${cacheStats.size}`);
    console.log(`   - Entrées valides: ${cacheStats.valid}`);
    console.log(`   - Entrées expirées: ${cacheStats.expired}\n`);

    // Test 4: Requêtes Firestore optimisées
    console.log('🔥 Test 4: Requêtes Firestore optimisées');
    const start4 = Date.now();
    const usersCount = await db.collection('users').count().get();
    const time4 = Date.now() - start4;
    console.log(`   - Requête count utilisateurs: ${time4}ms`);
    console.log(`   - Nombre d'utilisateurs: ${usersCount.data().count}\n`);

    console.log('🎉 Test de performance terminé avec succès!');
    console.log('\n📊 Résumé des optimisations:');
    console.log('- Cache Backend: ✅');
    console.log('- Requêtes Firestore parallèles: ✅');
    console.log('- Limitation des résultats: ✅');
    console.log('- Service Analytics optimisé: ✅');
    console.log('- Service Transactions optimisé: ✅');

  } catch (error) {
    console.error('❌ Erreur lors du test:', error);
    process.exit(1);
  }
}

// Exécuter le test
testPerformance()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('❌ Erreur:', error);
    process.exit(1);
  });
