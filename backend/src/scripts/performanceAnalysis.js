const axios = require('axios');

async function performanceAnalysis() {
  try {
    console.log('🔍 ANALYSE DE PERFORMANCE DES PAGES LENTES\n');
    console.log('=' .repeat(80));

    // 1. Login admin
    console.log('1️⃣ Connexion administrateur...');
    const startTime = Date.now();
    
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    const loginTime = Date.now() - startTime;
    console.log(`✅ Token obtenu en ${loginTime}ms\n`);

    // 2. Analyse du Tableau de bord
    console.log('2️⃣ ANALYSE TABLEAU DE BORD');
    console.log('-'.repeat(50));
    
    await analyzeEndpoint('Dashboard', 'http://localhost:3000/api/analytics/dashboard', token);
    
    // 3. Analyse des Abonnements
    console.log('\n3️⃣ ANALYSE ABONNEMENTS');
    console.log('-'.repeat(50));
    
    await analyzeEndpoint('Abonnements - Liste', 'http://localhost:3000/api/subscriptions', token);
    await analyzeEndpoint('Abonnements - Stats', 'http://localhost:3000/api/subscriptions/stats', token);
    
    // 4. Analyse des Transactions
    console.log('\n4️⃣ ANALYSE TRANSACTIONS');
    console.log('-'.repeat(50));
    
    await analyzeEndpoint('Transactions - Liste', 'http://localhost:3000/api/transactions', token);
    await analyzeEndpoint('Transactions - Stats', 'http://localhost:3000/api/transactions/stats', token);
    
    // 5. Analyse des dépendances
    console.log('\n5️⃣ ANALYSE DES DÉPENDANCES');
    console.log('-'.repeat(50));
    
    await analyzeDependencies(token);
    
    // 6. Analyse des requêtes Firestore
    console.log('\n6️⃣ ANALYSE DES REQUÊTES FIRESTORE');
    console.log('-'.repeat(50));
    
    await analyzeFirestoreQueries(token);
    
    // 7. Recommandations
    console.log('\n7️⃣ RECOMMANDATIONS D\'OPTIMISATION');
    console.log('=' .repeat(80));
    
    console.log('\n🚀 OPTIMISATIONS IMMÉDIATES:');
    console.log('   • Ajouter des indexes Firestore');
    console.log('   • Implémenter le cache Redis');
    console.log('   • Optimiser les requêtes Firestore');
    console.log('   • Ajouter de la pagination côté serveur');
    console.log('   • Implémenter du lazy loading');
    
    console.log('\n📊 OPTIMISATIONS MOYEN TERME:');
    console.log('   • Mettre en place du cache côté client');
    console.log('   • Optimiser les structures de données');
    console.log('   • Implémenter du streaming pour gros volumes');
    console.log('   • Ajouter des indicateurs de performance');
    
    console.log('\n🔧 OPTIMISATIONS LONG TERME:');
    console.log('   • Migrer vers une base de données plus performante');
    console.log('   • Implémenter du micro-caching');
    console.log('   • Optimiser les algorithmes de calcul');
    console.log('   • Mettre en place du monitoring avancé');

    console.log('\n🏁 Analyse de performance terminée');

  } catch (error) {
    console.log('❌ Erreur lors de l\'analyse:', error.message);
  }
}

async function analyzeEndpoint(name, url, token) {
  const iterations = 3;
  const times = [];
  
  console.log(`📊 Analyse de: ${name}`);
  
  for (let i = 0; i < iterations; i++) {
    try {
      const startTime = Date.now();
      const response = await axios.get(url, {
        headers: { 'Authorization': `Bearer ${token}` },
        timeout: 30000
      });
      const endTime = Date.now();
      const responseTime = endTime - startTime;
      
      times.push(responseTime);
      
      const dataSize = JSON.stringify(response.data).length;
      console.log(`   Test ${i + 1}: ${responseTime}ms (${dataSize} octets)`);
      
      // Analyser la structure des données
      if (i === 0) {
        console.log(`   Structure: ${Object.keys(response.data).join(', ')}`);
        if (response.data.data) {
          console.log(`   Sous-structure: ${Object.keys(response.data.data).join(', ')}`);
        }
      }
      
      // Pause entre les tests
      if (i < iterations - 1) {
        await new Promise(resolve => setTimeout(resolve, 1000));
      }
      
    } catch (error) {
      console.log(`   Test ${i + 1}: ❌ Erreur - ${error.message}`);
      times.push(30000); // Timeout
    }
  }
  
  // Calculer les statistiques
  const validTimes = times.filter(t => t < 30000);
  if (validTimes.length > 0) {
    const avgTime = validTimes.reduce((a, b) => a + b, 0) / validTimes.length;
    const minTime = Math.min(...validTimes);
    const maxTime = Math.max(...validTimes);
    
    console.log(`   ⏱️  Moyenne: ${avgTime.toFixed(0)}ms`);
    console.log(`   ⚡ Min: ${minTime}ms`);
    console.log(`   🐌 Max: ${maxTime}ms`);
    
    // Classification de performance
    if (avgTime < 500) {
      console.log(`   🟢 Performance: Excellente`);
    } else if (avgTime < 1500) {
      console.log(`   🟡 Performance: Bonne`);
    } else if (avgTime < 3000) {
      console.log(`   🟠 Performance: Moyenne`);
    } else {
      console.log(`   🔴 Performance: Lente`);
    }
  } else {
    console.log(`   ❌ Aucun test réussi`);
  }
  
  console.log('');
}

async function analyzeDependencies(token) {
  console.log('🔗 Analyse des dépendances...');
  
  // Test des endpoints dépendants
  const dependencies = [
    { name: 'Utilisateurs', url: 'http://localhost:3000/api/users' },
    { name: 'Health Check', url: 'http://localhost:3000/api/health' },
    { name: 'Admin Logs', url: 'http://localhost:3000/api/admin/audit-logs' }
  ];
  
  for (const dep of dependencies) {
    try {
      const startTime = Date.now();
      const response = await axios.get(dep.url, {
        headers: { 'Authorization': `Bearer ${token}` },
        timeout: 10000
      });
      const responseTime = Date.now() - startTime;
      
      console.log(`   ✅ ${dep.name}: ${responseTime}ms`);
    } catch (error) {
      console.log(`   ❌ ${dep.name}: ${error.message}`);
    }
  }
}

async function analyzeFirestoreQueries(token) {
  console.log('🔥 Analyse des requêtes Firestore...');
  
  try {
    // Simuler l'analyse des requêtes Firestore
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      timeout: 10000
    });
    
    const usersCount = usersResponse.data.data.users?.length || 0;
    console.log(`   📊 Utilisateurs: ${usersCount} documents`);
    
    const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      timeout: 10000
    });
    
    const subsCount = subsResponse.data.data.subscriptions?.length || 0;
    console.log(`   💳 Abonnements: ${subsCount} documents`);
    
    const txResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` },
      timeout: 10000
    });
    
    const txCount = txResponse.data.data.transactions?.length || 0;
    console.log(`   💰 Transactions: ${txCount} documents`);
    
    // Recommandations basées sur les volumes
    console.log('\n   📋 Recommandations Firestore:');
    if (usersCount > 100) {
      console.log('   • Ajouter un index sur le champ email');
      console.log('   • Implémenter de la pagination pour les utilisateurs');
    }
    if (subsCount > 100) {
      console.log('   • Ajouter un index sur le champ status');
      console.log('   • Optimiser les requêtes de stats');
    }
    if (txCount > 100) {
      console.log('   • Ajouter un index sur le champ date');
      console.log('   • Implémenter du sharding pour les transactions');
    }
    
  } catch (error) {
    console.log(`   ❌ Erreur Firestore: ${error.message}`);
  }
}

performanceAnalysis();
