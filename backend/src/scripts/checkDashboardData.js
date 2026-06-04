const axios = require('axios');

async function checkDashboardData() {
  try {
    console.log('🔍 Vérification des données du dashboard...');
    
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';
    
    const response = await axios.get('http://localhost:3000/api/counters/dashboard', {
      headers: {
        'Authorization': `Bearer ${token}`
      },
      timeout: 10000
    });
    
    console.log('✅ Dashboard Counters : OK');
    const data = response.data.data;
    
    console.log('📊 DONNÉES DU DASHBOARD:');
    console.log(`  Utilisateurs (counters): ${data.users.total}`);
    console.log(`  Abonnements (counters): ${data.subscriptions.total}`);
    console.log(`  Transactions (counters): ${data.transactions.total}`);
    console.log(`  Méthode de calcul: ${data.calculationMethod}`);
    
    // Comparaison avec les collections réelles
    console.log('\n🔍 COMPARAISON AVEC LES COLLECTIONS RÉELLES:');
    
    const { initializeFirebase, getDb } = require('../config/firebase');
    initializeFirebase();
    const db = getDb();
    
    const [usersSnapshot, subscriptionsSnapshot] = await Promise.all([
      db.collection('users').get(),
      db.collection('subscriptions').get()
    ]);
    
    const realUsers = usersSnapshot.docs.length;
    const realSubscriptions = subscriptionsSnapshot.docs.length;
    
    console.log(`Utilisateurs réels: ${realUsers} vs Compteurs: ${data.users.total}`);
    console.log(`Abonnements réels: ${realSubscriptions} vs Compteurs: ${data.subscriptions.total}`);
    
    if (realUsers !== data.users.total) {
      console.log('❌ INCOHÉRENCE: Utilisateurs');
    }
    
    if (realSubscriptions !== data.subscriptions.total) {
      console.log('❌ INCOHÉRENCE: Abonnements');
    }
    
    if (realUsers === data.users.total && realSubscriptions === data.subscriptions.total) {
      console.log('✅ DONNÉES COHÉRENTES');
    }
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
}

checkDashboardData();
