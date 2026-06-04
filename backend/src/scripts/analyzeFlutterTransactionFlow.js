require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function analyzeFlutterTransactionFlow() {
  try {
    console.log('🔍 Analyse du flux de transactions Flutter...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Analyser la structure des transactions existantes
    console.log('\n📊 ANALYSE DES TRANSACTIONS EXISTANTES:');
    console.log('='.repeat(60));
    
    const usersSnapshot = await db.collection('users').get();
    const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    let totalTransactions = 0;
    let incomeTransactions = 0;
    let expenseTransactions = 0;
    let transferTransactions = 0;
    
    for (const user of users) {
      const transactionsSnapshot = await db.collection('users')
        .doc(user.id)
        .collection('transactions')
        .get();
      
      const userTransactions = transactionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      totalTransactions += userTransactions.length;
      
      userTransactions.forEach(tx => {
        if (tx.type === 'income') incomeTransactions++;
        else if (tx.type === 'expense') expenseTransactions++;
        else if (tx.type === 'transfer') transferTransactions++;
        
        console.log(`📝 Transaction ${tx.id}:`);
        console.log(`   Type: ${tx.type}`);
        console.log(`   Montant: ${tx.amount}`);
        console.log(`   Catégorie: ${tx.category}`);
        console.log(`   Source: ${tx.source || 'N/A'}`);
        console.log(`   AccountId: ${tx.accountId || 'N/A'}`);
        console.log('---');
      });
    }
    
    console.log('\n📊 STATISTIQUES GLOBALES:');
    console.log('='.repeat(60));
    console.log(`Total transactions: ${totalTransactions}`);
    console.log(`Revenus: ${incomeTransactions}`);
    console.log(`Dépenses: ${expenseTransactions}`);
    console.log(`Transferts: ${transferTransactions}`);
    
    // Analyser le problème potentiel
    console.log('\n🔍 ANALYSE DU PROBLÈME FLUTTER:');
    console.log('='.repeat(60));
    
    if (incomeTransactions === 0) {
      console.log('❌ PROBLÈME DÉTECTÉ: Aucune transaction de revenu trouvée');
      console.log('   Possibles causes:');
      console.log('   1. Flutter n\'envoie pas les transactions de revenu');
      console.log('   2. Le backend rejette les revenus');
      console.log('   3. Validation incorrecte dans Flutter');
    } else {
      console.log('✅ Transactions de revenu trouvées dans la base de données');
      console.log('   Le problème peut être dans l\'interface Flutter');
    }
    
    // Vérifier la structure attendue vs réelle
    console.log('\n🔧 VÉRIFICATION DE LA STRUCTURE:');
    console.log('='.repeat(60));
    
    console.log('Structure attendue pour les revenus:');
    console.log('```json');
    console.log(JSON.stringify({
      userId: "user_id",
      accountId: "account_id", 
      title: "Titre du revenu",
      description: "Description",
      amount: 1000,
      type: "income",
      category: "Salaire",
      source: "Flutter App",
      date: "2026-03-19T13:00:00.000Z"
    }, null, 2));
    console.log('```');
    
    console.log('\n🎯 RECOMMANDATIONS:');
    console.log('='.repeat(60));
    
    if (incomeTransactions > 0) {
      console.log('✅ Le backend fonctionne correctement pour les revenus');
      console.log('🔍 Vérifier les points suivants dans Flutter:');
      console.log('   1. Le formulaire de création de revenu');
      console.log('   2. La validation du type "income"');
      console.log('   3. L\'envoi des données au backend');
      console.log('   4. La gestion des erreurs dans l\'interface');
    } else {
      console.log('🔧 Vérifier le backend:');
      console.log('   1. Validation du champ "type"');
      console.log('   2. Enregistrement dans Firebase');
      console.log('   3. Réponse API correcte');
    }
    
    console.log('\n📋 ANALYSE TERMINÉE');
    
  } catch (error) {
    console.error('❌ Erreur lors de l\'analyse:', error.message);
  }
}

analyzeFlutterTransactionFlow();
