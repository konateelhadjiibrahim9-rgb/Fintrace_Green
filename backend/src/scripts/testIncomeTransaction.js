require('dotenv').config();
const axios = require('axios');

async function testIncomeTransaction() {
  try {
    console.log('🧪 Test de création de transaction de revenu...');
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    // Test avec une transaction de revenu
    const incomeTransactionData = {
      userId: "JAxczXl6tSOT7jKXdNvvY7tXPDp1",
      title: "Test Revenu - Salaire",
      description: "Test de transaction de revenu",
      amount: 5000,
      type: "income",  // Type de revenu
      category: "Salaire",
      source: "Test Système",
      date: "2026-03-19T13:00:00.000Z"
    };
    
    console.log('📤 Envoi des données de revenu:', JSON.stringify(incomeTransactionData, null, 2));
    
    const response = await axios.post('http://localhost:3000/api/transactions', incomeTransactionData, {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json'
      },
      timeout: 10000
    });
    
    console.log('✅ Transaction de revenu créée avec succès!');
    console.log('Réponse:', JSON.stringify(response.data, null, 2));
    
    // Vérifier que la transaction a été bien enregistrée
    if (response.data.success) {
      console.log('\n🔍 Vérification de la transaction créée...');
      
      const { initializeFirebase, getDb } = require('../config/firebase');
      initializeFirebase();
      const db = getDb();
      
      const transactionDoc = await db.collection('users')
        .doc(incomeTransactionData.userId)
        .collection('transactions')
        .doc(response.data.data.id)
        .get();
      
      if (transactionDoc.exists) {
        const savedTransaction = transactionDoc.data();
        console.log('✅ Transaction bien enregistrée dans Firebase:');
        console.log(`  ID: ${savedTransaction.id}`);
        console.log(`  Titre: ${savedTransaction.title}`);
        console.log(`  Montant: ${savedTransaction.amount}`);
        console.log(`  Type: ${savedTransaction.type}`);
        console.log(`  Date: ${savedTransaction.date}`);
      } else {
        console.log('❌ Transaction non trouvée dans Firebase');
      }
    }
    
  } catch (error) {
    console.error('❌ Échec de création de transaction de revenu:');
    if (error.response) {
      console.error('Statut:', error.response.status);
      console.error('Données:', JSON.stringify(error.response.data, null, 2));
    } else {
      console.error('Erreur:', error.message);
    }
  }
}

testIncomeTransaction();
