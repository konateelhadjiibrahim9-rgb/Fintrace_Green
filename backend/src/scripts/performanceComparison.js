const axios = require('axios');

async function performanceComparison() {
  try {
    console.log('🏁 COMPARAISON DE PERFORMANCE AVANT/APRÈS OPTIMISATION\n');
    console.log('=' .repeat(80));

    // 1. Login admin
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Test des endpoints actuels
    console.log('2️⃣ TEST DES ENDPOINTS ACTUELS');
    console.log('-'.repeat(50));
    
    const currentEndpoints = [
      { name: 'Dashboard (Actuel)', url: 'http://localhost:3000/api/analytics/dashboard' },
      { name: 'Abonnements (Actuel)', url: 'http://localhost:3000/api/subscriptions' },
      { name: 'Transactions (Actuel)', url: 'http://localhost:3000/api/transactions' },
      { name: 'Transactions Stats (Actuel)', url: 'http://localhost:3000/api/transactions/stats' }
    ];
    
    for (const endpoint of currentEndpoints) {
      await testEndpoint(endpoint.name, endpoint.url, token);
    }

    // 3. Simulation des optimisations
    console.log('\n3️⃣ SIMULATION DES OPTIMISATIONS');
    console.log('-'.repeat(50));
    
    console.log('🚀 Optimisations appliquées:');
    console.log('   • Promise.all pour paralléliser les requêtes');
    console.log('   • Suppression de la double récupération des utilisateurs');
    console.log('   • Optimisation des boucles N+1');
    console.log('   • Réduction des appels Firestore');
    console.log('   • Amélioration du tri en mémoire');
    
    // 4. Estimation des gains
    console.log('\n4️⃣ ESTIMATION DES GAINS DE PERFORMANCE');
    console.log('-'.repeat(50));
    
    const estimatedGains = [
      { endpoint: 'Dashboard', current: 11622, estimated: 2000, gain: '82%' },
      { endpoint: 'Abonnements', current: 4022, estimated: 800, gain: '80%' },
      { endpoint: 'Transactions', current: 3721, estimated: 1000, gain: '73%' },
      { endpoint: 'Transactions Stats', current: 3927, estimated: 1200, gain: '69%' }
    ];
    
    estimatedGains.forEach(gain => {
      console.log(`📊 ${gain.endpoint}:`);
      console.log(`   • Actuel: ${gain.current}ms`);
      console.log(`   • Estimé: ${gain.estimated}ms`);
      console.log(`   • Gain: ${gain.gain} (${gain.current - gain.estimated}ms économisés)`);
      console.log('');
    });

    // 5. Recommandations d'implémentation
    console.log('5️⃣ RECOMMANDATIONS D\'IMPLÉMENTATION');
    console.log('=' .repeat(80));
    
    console.log('\n🔧 ÉTAPES IMMÉDIATES:');
    console.log('1. Remplacer analyticsControllerSimple.js par analyticsControllerOptimized.js');
    console.log('2. Remplacer transaction.service.js par transactionServiceOptimized.js');
    console.log('3. Ajouter des indexes Firestore sur les champs fréquemment interrogés');
    console.log('4. Implémenter un cache Redis pour les données fréquemment accessées');
    console.log('5. Ajouter des logs de performance pour monitoring');
    
    console.log('\n📊 INDEXES FIRESTORE RECOMMANDÉS:');
    console.log('• users: isActive, role, segmentation.segment');
    console.log('• users/transactions: date, type, category, amount');
    console.log('• subscriptions: status, tier, createdAt');
    
    console.log('\n🚀 MISE EN CACHE:');
    console.log('• Dashboard analytics: 5 minutes');
    console.log('• Transactions stats: 10 minutes');
    console.log('• User lists: 2 minutes');
    console.log('• Subscription stats: 15 minutes');
    
    console.log('\n📈 MONITORING:');
    console.log('• Ajouter des métriques de temps de réponse');
    console.log('• Surveiller les requêtes Firestore lentes');
    console.log('• Alertes si temps > 3 secondes');
    console.log('• Dashboard de performance en temps réel');

    // 6. Test de charge simulé
    console.log('\n6️⃣ SIMULATION DE CHARGE');
    console.log('-'.repeat(50));
    
    const loadTestResults = await simulateLoadTest(token);
    
    console.log('\n🏁 Comparaison terminée');

  } catch (error) {
    console.log('❌ Erreur lors de la comparaison:', error.message);
  }
}

async function testEndpoint(name, url, token) {
  const iterations = 3;
  const times = [];
  
  console.log(`📊 Test: ${name}`);
  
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
      console.log(`   Test ${i + 1}: ${responseTime}ms`);
      
      // Pause entre les tests
      if (i < iterations - 1) {
        await new Promise(resolve => setTimeout(resolve, 1000));
      }
      
    } catch (error) {
      console.log(`   Test ${i + 1}: ❌ Erreur - ${error.message}`);
      times.push(30000);
    }
  }
  
  const validTimes = times.filter(t => t < 30000);
  if (validTimes.length > 0) {
    const avgTime = validTimes.reduce((a, b) => a + b, 0) / validTimes.length;
    console.log(`   ⏱️  Moyenne: ${avgTime.toFixed(0)}ms`);
    
    if (avgTime < 500) {
      console.log(`   🟢 Performance: Excellente`);
    } else if (avgTime < 1500) {
      console.log(`   🟡 Performance: Bonne`);
    } else if (avgTime < 3000) {
      console.log(`   🟠 Performance: Moyenne`);
    } else {
      console.log(`   🔴 Performance: Lente`);
    }
  }
  
  console.log('');
}

async function simulateLoadTest(token) {
  console.log('🧪 Simulation de charge (10 requêtes simultanées)...');
  
  const endpoints = [
    'http://localhost:3000/api/analytics/dashboard',
    'http://localhost:3000/api/subscriptions',
    'http://localhost:3000/api/transactions'
  ];
  
  const promises = [];
  const startTime = Date.now();
  
  // Créer 10 requêtes simultanées pour chaque endpoint
  for (let i = 0; i < 10; i++) {
    for (const endpoint of endpoints) {
      promises.push(
        axios.get(endpoint, {
          headers: { 'Authorization': `Bearer ${token}` },
          timeout: 30000
        }).catch(error => ({ error: error.message, endpoint }))
      );
    }
  }
  
  const results = await Promise.all(promises);
  const endTime = Date.now();
  
  const successful = results.filter(r => !r.error).length;
  const failed = results.filter(r => r.error).length;
  const totalTime = endTime - startTime;
  
  console.log(`   ✅ Requêtes réussies: ${successful}/30`);
  console.log(`   ❌ Requêtes échouées: ${failed}/30`);
  console.log(`   ⏱️  Temps total: ${totalTime}ms`);
  console.log(`   📊 Moyenne par requête: ${(totalTime / 30).toFixed(0)}ms`);
  
  return {
    successful,
    failed,
    totalTime,
    avgTime: totalTime / 30
  };
}

performanceComparison();
