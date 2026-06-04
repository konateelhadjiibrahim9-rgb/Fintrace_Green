require('dotenv').config();
const axios = require('axios');

async function diagnoseFlutterDashboard() {
  try {
    console.log('🔍 Diagnostic du Dashboard Flutter...');
    
    // 1. Vérifier que l'API backend fonctionne
    console.log('\n📡 1. TEST API BACKEND:');
    try {
      const response = await axios.get('http://localhost:3000/api/counters/dashboard', {
        headers: {
          'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo'
        },
        timeout: 10000
      });
      
      const data = response.data.data;
      console.log('✅ API Backend fonctionne:');
      console.log(`   Utilisateurs: ${data.users.total}`);
      console.log(`   Abonnements: ${data.subscriptions.total}`);
      console.log(`   Transactions: ${data.transactions.total}`);
      console.log(`   Revenus: ${data.transactions.revenue} FCFA`);
      
      if (data.transactions.total === 0) {
        console.log('❌ PROBLÈME: Les transactions sont à 0 dans l\'API');
        console.log('   Le problème est dans le backend');
      } else {
        console.log('✅ Backend OK - Le problème est dans Flutter');
      }
      
    } catch (error) {
      console.log('❌ Erreur API Backend:', error.message);
      return;
    }
    
    // 2. Analyser les providers Flutter
    console.log('\n📱 2. ANALYSE PROVIDERS FLUTTER:');
    console.log('   HomeScreen utilise: balanceProvider');
    console.log('   AnalyticsScreen utilise: statisticsProvider');
    console.log('   Transactions utilisent: recentTransactionsProvider');
    
    // 3. Vérifier la structure des données attendues par Flutter
    console.log('\n🔧 3. VÉRIFICATION STRUCTURE DONNÉES:');
    console.log('   HomeScreen attend: balance (double)');
    console.log('   AnalyticsScreen attend: statistics (dépenses/revenus par catégorie)');
    console.log('   SimplifiedAnalyticsScreen attend: transactions (liste)');
    
    // 4. Diagnostic des problèmes possibles
    console.log('\n🚨 4. PROBLÈMES POSSIBLES DANS FLUTTER:');
    console.log('   a) Provider non initialisé');
    console.log('   b) Mauvaise structure de données reçues');
    console.log('   c) Widget en état de loading permanent');
    console.log('   d) Erreur de parsing des données');
    console.log('   e) Interface utilisateur mal configurée');
    
    // 5. Recommandations
    console.log('\n💡 5. RECOMMANDATIONS:');
    console.log('   1. Vérifier les logs de la console Flutter');
    console.log('   2. Ajouter des logs de debug dans les providers');
    console.log('   3. Vérifier l\'authentification utilisateur');
    console.log('   4. Tester avec des données mockées');
    console.log('   5. Vérifier la connexion Firebase dans Flutter');
    
    console.log('\n📋 DIAGNOSTIC TERMINÉ');
    
  } catch (error) {
    console.error('❌ Erreur générale:', error.message);
  }
}

diagnoseFlutterDashboard();
