require('dotenv').config();
const axios = require('axios');

async function testTransactionTypes() {
  try {
    console.log('🧪 Test de création de différents types de transactions...');
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    const userId = "JAxczXl6tSOT7jKXdNvvY7tXPDp1";
    
    // Tests de différents types de transactions
    const transactionTests = [
      {
        name: "Revenu",
        data: {
          userId,
          title: "Test Revenu - Salaire",
          description: "Test transaction de revenu",
          amount: 5000,
          type: "income",
          category: "Salaire",
          source: "Test Système"
        }
      },
      {
        name: "Dépense",
        data: {
          userId,
          title: "Test Dépense - Courses",
          description: "Test transaction de dépense",
          amount: 150,
          type: "expense",
          category: "Alimentation",
          source: "Test Système"
        }
      },
      {
        name: "Transfert",
        data: {
          userId,
          title: "Test Transfert - Virement",
          description: "Test transaction de transfert",
          amount: 2000,
          type: "transfer",
          category: "Virement",
          source: "Test Système"
        }
      }
    ];
    
    for (const test of transactionTests) {
      console.log(`\n🧪 Test: ${test.name}`);
      console.log('📤 Données:', JSON.stringify(test.data, null, 2));
      
      try {
        const response = await axios.post('http://localhost:3000/api/transactions', test.data, {
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json'
          },
          timeout: 10000
        });
        
        console.log(`✅ ${test.name} créée avec succès!`);
        console.log(`   ID: ${response.data.data.id}`);
        console.log(`   Type: ${response.data.data.type}`);
        console.log(`   Montant: ${response.data.data.amount}`);
        
      } catch (error) {
        console.log(`❌ Échec création ${test.name}:`);
        if (error.response) {
          console.log(`   Statut: ${error.response.status}`);
          console.log(`   Erreur: ${error.response.data?.error?.message || error.response.data?.message}`);
        } else {
          console.log(`   Erreur: ${error.message}`);
        }
      }
    }
    
    console.log('\n📊 Vérification finale...');
    
    // Vérifier que toutes les transactions ont été créées
    const { initializeFirebase, getDb } = require('../config/firebase');
    initializeFirebase();
    const db = getDb();
    
    const transactionsSnapshot = await db.collection('users')
      .doc(userId)
      .collection('transactions')
      .get();
    
    const transactions = transactionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    console.log(`\n📋 Total transactions créées: ${transactions.length}`);
    
    const incomeTransactions = transactions.filter(t => t.type === 'income');
    const expenseTransactions = transactions.filter(t => t.type === 'expense');
    const transferTransactions = transactions.filter(t => t.type === 'transfer');
    
    console.log(`💰 Revenus: ${incomeTransactions.length}`);
    incomeTransactions.forEach(t => console.log(`   - ${t.title}: ${t.amount}`));
    
    console.log(`💸 Dépenses: ${expenseTransactions.length}`);
    expenseTransactions.forEach(t => console.log(`   - ${t.title}: ${t.amount}`));
    
    console.log(`🔄 Transferts: ${transferTransactions.length}`);
    transferTransactions.forEach(t => console.log(`   - ${t.title}: ${t.amount}`));
    
    console.log('\n✅ Tests terminés');
    
  } catch (error) {
    console.error('❌ Erreur générale:', error.message);
  }
}

testTransactionTypes();
