require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function checkTransactionStats() {
  try {
    console.log('🔍 Vérification des statistiques de transactions...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Récupérer les transactions de tous les utilisateurs
    const usersSnapshot = await db.collection('users').get();
    const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    console.log(`\n📊 ANALYSE DES TRANSACTIONS POUR ${users.length} UTILISATEURS`);
    console.log('='.repeat(60));
    
    let totalTransactions = 0;
    let totalIncome = 0;
    let totalExpense = 0;
    let totalTransfers = 0;
    
    for (const user of users) {
      const transactionsSnapshot = await db.collection('users')
        .doc(user.id)
        .collection('transactions')
        .get();
      
      const userTransactions = transactionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      
      if (userTransactions.length > 0) {
        console.log(`\n👤 Utilisateur: ${user.fullName || user.email || 'N/A'} (${userTransactions.length} transactions)`);
        
        userTransactions.forEach(tx => {
          totalTransactions++;
          const amount = tx.amount || 0;
          
          if (tx.type === 'income') {
            totalIncome += amount;
            console.log(`  💰 Revenu: ${tx.title} - ${amount}`);
          } else if (tx.type === 'expense') {
            totalExpense += amount;
            console.log(`  💸 Dépense: ${tx.title} - ${amount}`);
          } else if (tx.type === 'transfer') {
            totalTransfers += amount;
            console.log(`  🔄 Transfert: ${tx.title} - ${amount}`);
          } else {
            console.log(`  ❓ Type inconnu: ${tx.title} - ${tx.type} - ${amount}`);
          }
        });
      }
    }
    
    console.log('\n📊 STATISTIQUES GLOBALES:');
    console.log('='.repeat(60));
    console.log(`Total transactions: ${totalTransactions}`);
    console.log(`Total revenus: ${totalIncome}`);
    console.log(`Total dépenses: ${totalExpense}`);
    console.log(`Total transferts: ${totalTransfers}`);
    console.log(`Flux net: ${totalIncome - totalExpense}`);
    
    // Vérifier si les revenus peuvent être enregistrés
    console.log('\n🧪 TEST DE CRÉATION DE REVENU:');
    console.log('='.repeat(60));
    
    const testUserId = users.length > 0 ? users[0].id : "test_user";
    const testIncomeData = {
      userId: testUserId,
      title: "Test Revenu - Vérification",
      description: "Test pour vérifier l'enregistrement des revenus",
      amount: 1000,
      type: "income",
      category: "Test",
      source: "Vérification Système",
      date: new Date().toISOString()
    };
    
    console.log('Données de test:', JSON.stringify(testIncomeData, null, 2));
    
    // Simuler la création via le service
    const transactionService = require('../services/transaction.service');
    
    try {
      const createdTransaction = await transactionService.createTransaction(testIncomeData);
      console.log('✅ Transaction de revenu créée avec succès via service:');
      console.log(`   ID: ${createdTransaction.id}`);
      console.log(`   Type: ${createdTransaction.type}`);
      console.log(`   Montant: ${createdTransaction.amount}`);
      
      // Vérifier dans Firebase
      const verificationSnapshot = await db.collection('users')
        .doc(testUserId)
        .collection('transactions')
        .doc(createdTransaction.id)
        .get();
      
      if (verificationSnapshot.exists) {
        const savedData = verificationSnapshot.data();
        console.log('✅ Transaction bien enregistrée dans Firebase:');
        console.log(`   Type: ${savedData.type}`);
        console.log(`   Montant: ${savedData.amount}`);
        console.log(`   Date: ${savedData.date}`);
      } else {
        console.log('❌ Transaction non trouvée dans Firebase');
      }
      
    } catch (error) {
      console.error('❌ Erreur lors de la création de revenu:');
      console.error(`   Message: ${error.message}`);
      console.error(`   Code: ${error.code}`);
    }
    
    console.log('\n📋 VÉRIFICATION TERMINÉE');
    
  } catch (error) {
    console.error('❌ Erreur générale:', error.message);
  }
}

checkTransactionStats();
