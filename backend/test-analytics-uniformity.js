const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

/**
 * Script de test pour vérifier l'uniformité du fonctionnement
 * entre le service d'analytics et le service de transactions
 */

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

// Initialiser Firebase dans le config avant de charger les services
const { initializeFirebase } = require('./src/config/firebase');
initializeFirebase();

const analyticsService = require('./src/services/analytics.service');
const transactionService = require('./src/services/transaction.service');

async function testUniformity() {
  console.log('🧪 Test d\'uniformité du fonctionnement...\n');

  try {
    // Test 1: Récupérer les stats du dashboard
    console.log('📊 Test 1: Stats Dashboard (Analytics Service)');
    const dashboardStats = await analyticsService.getDashboardStats();
    console.log(`   - Total transactions: ${dashboardStats.transactions.total}`);
    console.log(`   - Total revenus: ${dashboardStats.transactions.totalIncome}`);
    console.log(`   - Total dépenses: ${dashboardStats.transactions.totalExpense}`);
    console.log(`   - Flux net: ${dashboardStats.transactions.totalVolume}\n`);

    // Test 2: Récupérer les stats des transactions
    console.log('💳 Test 2: Stats Transactions (Transaction Service)');
    const txStats = await transactionService.getTransactionStats({});
    console.log(`   - Total transactions: ${txStats.totalTransactions}`);
    console.log(`   - Total revenus: ${txStats.totalIncome}`);
    console.log(`   - Total dépenses: ${txStats.totalExpense}`);
    console.log(`   - Flux net: ${txStats.netFlow}\n`);

    // Test 3: Comparer les résultats
    console.log('🔍 Test 3: Comparaison des résultats');
    const txMatch = dashboardStats.transactions.total === txStats.totalTransactions;
    const incomeMatch = dashboardStats.transactions.totalIncome === txStats.totalIncome;
    const expenseMatch = dashboardStats.transactions.totalExpense === txStats.totalExpense;
    const netMatch = dashboardStats.transactions.totalVolume === txStats.netFlow;

    console.log(`   - Total transactions: ${txMatch ? '✅' : '❌'}`);
    console.log(`   - Total revenus: ${incomeMatch ? '✅' : '❌'}`);
    console.log(`   - Total dépenses: ${expenseMatch ? '✅' : '❌'}`);
    console.log(`   - Flux net: ${netMatch ? '✅' : '❌'}\n`);

    if (txMatch && incomeMatch && expenseMatch && netMatch) {
      console.log('🎉 Test d\'uniformité réussi!');
      console.log('\n✅ Les services utilisent la même logique de catégorisation');
    } else {
      console.log('⚠️ Incohérences détectées entre les services');
      if (!txMatch) console.log(`   - Transactions: Dashboard=${dashboardStats.transactions.total}, TxService=${txStats.totalTransactions}`);
      if (!incomeMatch) console.log(`   - Revenus: Dashboard=${dashboardStats.transactions.totalIncome}, TxService=${txStats.totalIncome}`);
      if (!expenseMatch) console.log(`   - Dépenses: Dashboard=${dashboardStats.transactions.totalExpense}, TxService=${txStats.totalExpense}`);
      if (!netMatch) console.log(`   - Flux net: Dashboard=${dashboardStats.transactions.totalVolume}, TxService=${txStats.netFlow}`);
    }

  } catch (error) {
    console.error('❌ Erreur lors du test:', error);
    process.exit(1);
  }
}

// Exécuter le test
testUniformity()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('❌ Erreur:', error);
    process.exit(1);
  });
