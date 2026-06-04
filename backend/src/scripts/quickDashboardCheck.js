require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function quickDashboardCheck() {
  try {
    console.log('🔍 Vérification rapide du dashboard...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Vérifier les collections
    const [usersSnapshot, subscriptionsSnapshot, transactionsSnapshot] = await Promise.all([
      db.collection('users').get(),
      db.collection('subscriptions').get(),
      db.collection('users').doc('JAxczXl6tSOT7jKXdNvvY7tXPDp1').collection('transactions').get()
    ]);
    
    const users = usersSnapshot.docs.length;
    const subscriptions = subscriptionsSnapshot.docs.length;
    const transactions = transactionsSnapshot.docs.length;
    
    console.log('\n📊 DONNÉES RÉELLES:');
    console.log(`   Utilisateurs: ${users}`);
    console.log(`   Abonnements: ${subscriptions}`);
    console.log(`   Transactions: ${transactions}`);
    
    // Tester l'API dashboard
    try {
      const axios = require('axios');
      const response = await axios.get('http://localhost:3000/api/counters/dashboard', {
        headers: {
          'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo'
        },
        timeout: 5000
      });
      
      const data = response.data.data;
      console.log('\n📊 DONNÉES DASHBOARD API:');
      console.log(`   Utilisateurs: ${data.users.total}`);
      console.log(`   Abonnements: ${data.subscriptions.total}`);
      console.log(`   Transactions: ${data.transactions.total}`);
      
      // Comparer
      console.log('\n🔍 COMPARAISON:');
      console.log(`   Utilisateurs: ${users === data.users.total ? '✅' : '❌'} (${users} vs ${data.users.total})`);
      console.log(`   Abonnements: ${subscriptions === data.subscriptions.total ? '✅' : '❌'} (${subscriptions} vs ${data.subscriptions.total})`);
      console.log(`   Transactions: ${transactions === data.transactions.total ? '✅' : '❌'} (${transactions} vs ${data.transactions.total})`);
      
    } catch (error) {
      console.log('\n❌ Erreur API dashboard:', error.message);
    }
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
}

quickDashboardCheck();
