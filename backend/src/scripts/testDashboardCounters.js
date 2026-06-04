require('dotenv').config();
const axios = require('axios');

async function testDashboard() {
  try {
    console.log('🧪 Test de l\'API des compteurs du dashboard...');
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    const response = await axios.get('http://localhost:3000/api/counters/dashboard', {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json'
      },
      timeout: 30000
    });
    
    console.log('✅ API des compteurs du dashboard fonctionnelle!');
    console.log('Réponse:', JSON.stringify(response.data, null, 2));
    
  } catch (error) {
    console.error('❌ Échec de l\'API des compteurs du dashboard:');
    if (error.response) {
      console.error('Statut:', error.response.status);
      console.error('Données:', JSON.stringify(error.response.data, null, 2));
    } else if (error.code === 'ECONNRESET') {
      console.error('Erreur: Connexion réinitialisée - le serveur redémarre peut-être');
    } else {
      console.error('Erreur:', error.message);
    }
  }
}

testDashboard();
