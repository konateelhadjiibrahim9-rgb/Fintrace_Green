const axios = require('axios');

async function testActiveTrialFilter() {
  try {
    console.log('🔍 Test du filtre "Actifs + Essai"...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Test du filtre "active_trial"
    console.log('2️⃣ Test du filtre "active_trial"...');
    const activeTrialResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20, status: 'active_trial' }
    });
    
    const activeTrialSubs = activeTrialResponse.data.data.subscriptions || [];
    console.log(`   ✅ Filtre "active_trial": ${activeTrialSubs.length} abonnements`);
    
    // 3. Test du filtre "active"
    console.log('3️⃣ Test du filtre "active"...');
    const activeResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20, status: 'active' }
    });
    
    const activeSubs = activeResponse.data.data.subscriptions || [];
    console.log(`   ✅ Filtre "active": ${activeSubs.length} abonnements`);
    
    // 4. Test du filtre "trial"
    console.log('4️⃣ Test du filtre "trial"...');
    const trialResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20, status: 'trial' }
    });
    
    const trialSubs = trialResponse.data.data.subscriptions || [];
    console.log(`   ✅ Filtre "trial": ${trialSubs.length} abonnements`);
    
    // 5. Test sans filtre
    console.log('5️⃣ Test sans filtre...');
    const allResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20 }
    });
    
    const allSubs = allResponse.data.data.subscriptions || [];
    console.log(`   ✅ Sans filtre: ${allSubs.length} abonnements`);

    // 6. Analyse des résultats
    console.log('\n📊 Analyse des résultats:');
    
    const activeCount = allSubs.filter(sub => sub.status === 'active').length;
    const trialCount = allSubs.filter(sub => sub.status === 'trial').length;
    const expectedActiveTrial = activeCount + trialCount;
    
    console.log(`   • Total abonnements: ${allSubs.length}`);
    console.log(`   • Actifs: ${activeCount}`);
    console.log(`   • Essai: ${trialCount}`);
    console.log(`   • Attendu "active_trial": ${expectedActiveTrial}`);
    console.log(`   • Obtenus "active_trial": ${activeTrialSubs.length}`);
    
    // 7. Vérification
    console.log('\n🔍 Vérification du filtre:');
    if (activeTrialSubs.length === expectedActiveTrial) {
      console.log('✅ Filtre "active_trial" fonctionne parfaitement !');
      
      console.log('\n📋 Détail des abonnements "active_trial":');
      activeTrialSubs.forEach((sub, index) => {
        console.log(`   ${index + 1}. ${sub.userName || sub.userId}`);
        console.log(`      • Tier: ${sub.tier}`);
        console.log(`      • Statut: ${sub.status}`);
        console.log(`      • Prix: ${sub.price ? sub.price.toLocaleString('fr-FR') + ' XOF' : 'Gratuit'}`);
      });
      
    } else {
      console.log('❌ Filtre "active_trial" a un problème !');
      console.log(`   • Attendu: ${expectedActiveTrial}`);
      console.log(`   • Obtenus: ${activeTrialSubs.length}`);
      console.log(`   • Différence: ${Math.abs(expectedActiveTrial - activeTrialSubs.length)}`);
    }

    // 8. Test du frontend
    console.log('\n🌐 Test du frontend:');
    console.log('   • URL: http://localhost:8080/subscriptions');
    console.log('   • Filtre par défaut: "Actifs + Essai"');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');
    console.log('   • Action: Vérifier que seul les abonnements actifs/essai sont affichés');

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testActiveTrialFilter();
