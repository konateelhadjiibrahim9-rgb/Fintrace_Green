require('dotenv').config();
const axios = require('axios');

async function testFlutterTransaction() {
  try {
    console.log('🧪 Test de création de transaction via Flutter...');
    
    // Simuler la structure de données que Flutter envoie
    const flutterTransactionData = {
      userId: "JAxczXl6tSOT7jKXdNvvY7tXPDp1",
      accountId: "default_account_test", // Simuler un compte par défaut
      title: "Test Revenu Flutter",
      description: "Test transaction de revenu depuis Flutter",
      amount: 2500,
      type: "income", // Type de revenu
      category: "Salaire",
      source: "Flutter App",
      date: new Date().toISOString()
    };
    
    console.log('📤 Données Flutter:', JSON.stringify(flutterTransactionData, null, 2));
    
    const response = await axios.post('http://localhost:3000/api/transactions', flutterTransactionData, {
      headers: {
        'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo',
        'Content-Type': 'application/json'
      },
      timeout: 10000
    });
    
    console.log('✅ Transaction Flutter créée avec succès!');
    console.log('Réponse:', JSON.stringify(response.data, null, 2));
    
    // Vérifier que la transaction est bien enregistrée
    if (response.data.success) {
      console.log('\n🔍 Vérification dans Firebase...');
      
      const { initializeFirebase, getDb } = require('../config/firebase');
      initializeFirebase();
      const db = getDb();
      
      const transactionDoc = await db.collection('users')
        .doc(flutterTransactionData.userId)
        .collection('transactions')
        .doc(response.data.data.id)
        .get();
      
      if (transactionDoc.exists) {
        const savedTransaction = transactionDoc.data();
        console.log('✅ Transaction bien enregistrée:');
        console.log(`  ID: ${savedTransaction.id}`);
        console.log(`  Type: ${savedTransaction.type}`);
        console.log(`  Montant: ${savedTransaction.amount}`);
        console.log(`  Catégorie: ${savedTransaction.category}`);
        console.log(`  Source: ${savedTransaction.source}`);
        
        // Vérifier que c'est bien un revenu
        if (savedTransaction.type === 'income') {
          console.log('✅ CONFIRMÉ: Transaction de revenu bien enregistrée');
        } else {
          console.log('❌ ERREUR: Type de transaction incorrect');
        }
      } else {
        console.log('❌ Transaction non trouvée dans Firebase');
      }
    }
    
  } catch (error) {
    console.error('❌ Échec de création de transaction Flutter:');
    if (error.response) {
      console.error('Statut:', error.response.status);
      console.error('Données:', JSON.stringify(error.response.data, null, 2));
    } else {
      console.error('Erreur:', error.message);
    }
  }
}

testFlutterTransaction();
