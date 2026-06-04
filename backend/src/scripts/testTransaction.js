require('dotenv').config();
const axios = require('axios');

async function testTransaction() {
  try {
    console.log('🧪 Test de création de transaction...');
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    const transactionData = {
      userId: "test_user_123",
      title: "Transaction Test",
      amount: 1000,
      type: "expense",
      category: "Transport",
      source: "Mobile Money - Orange"
    };
    
    console.log('📤 Envoi des données:', JSON.stringify(transactionData, null, 2));
    
    const response = await axios.post('http://localhost:3000/api/transactions', transactionData, {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json'
      },
      timeout: 10000
    });
    
    console.log('✅ Transaction créée avec succès!');
    console.log('Réponse:', JSON.stringify(response.data, null, 2));
    
  } catch (error) {
    console.error('❌ Échec de création de transaction:');
    if (error.response) {
      console.error('Statut:', error.response.status);
      console.error('Données:', JSON.stringify(error.response.data, null, 2));
    } else {
      console.error('Erreur:', error.message);
    }
  }
}

testTransaction();
