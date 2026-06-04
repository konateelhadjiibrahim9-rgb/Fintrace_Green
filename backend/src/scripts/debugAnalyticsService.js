require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function debugAnalyticsService() {
  try {
    console.log('🔍 Debug direct du Analytics Service...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    console.log('✅ Firebase initialisé');
    
    // Test direct des requêtes Firestore
    console.log('\n📊 Test requêtes Firestore:');
    
    // Test users collection
    const usersSnap = await db.collection('users').get();
    console.log(`✅ Users: ${usersSnap.docs.length} documents`);
    
    // Test subscriptions collection
    const subsSnap = await db.collection('subscriptions').get();
    console.log(`✅ Subscriptions: ${subsSnap.docs.length} documents`);
    
    // Test transactions for each user
    let totalTransactions = 0;
    for (const userDoc of usersSnap.docs) {
      const txSnap = await userDoc.ref.collection('transactions').get();
      totalTransactions += txSnap.size;
      console.log(`   User ${userDoc.id}: ${txSnap.size} transactions`);
    }
    console.log(`✅ Total transactions: ${totalTransactions}`);
    
    // Now test the actual service
    console.log('\n🔧 Test AnalyticsService direct:');
    const analyticsService = require('../services/analytics.service');
    
    console.log('Appel de getDashboardStats()...');
    const stats = await analyticsService.getDashboardStats();
    
    console.log('\n📊 Résultat retourné:');
    console.log(JSON.stringify(stats, null, 2));
    
    // Vérifier la structure
    console.log('\n🔍 Vérification des valeurs:');
    console.log(`users.total: ${stats.users?.total} (type: ${typeof stats.users?.total})`);
    console.log(`users.active: ${stats.users?.active} (type: ${typeof stats.users?.active})`);
    console.log(`subscriptions.active: ${stats.subscriptions?.active} (type: ${typeof stats.subscriptions?.active})`);
    console.log(`transactions.total: ${stats.transactions?.total} (type: ${typeof stats.transactions?.total})`);
    
    if (stats.users?.total === undefined) {
      console.log('\n❌ PROBLÈME: Les valeurs sont undefined');
      console.log('   Cela peut être dû à:');
      console.log('   1. Le service n\'est pas correctement exporté');
      console.log('   2. Les données Firestore ne sont pas accessibles');
      console.log('   3. Une erreur silencieuse dans le service');
    } else {
      console.log('\n✅ Service fonctionne correctement!');
    }
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    console.error('Stack:', error.stack);
  }
}

debugAnalyticsService();
