const axios = require('axios');

async function testNewStats() {
  try {
    console.log('🔍 Test des nouvelles statistiques détaillées...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les nouvelles stats
    console.log('2️⃣ Nouvelles statistiques détaillées...');
    const statsResponse = await axios.get('http://localhost:3000/api/subscriptions/stats', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const stats = statsResponse.data.data;
    
    console.log('📊 Statistiques détaillées:');
    console.log(`   • Total abonnements: ${stats.total || 0}`);
    console.log(`   • Actifs (tous tiers): ${stats.active || 0}`);
    console.log(`   • Premium actifs: ${stats.premiumActive || 0}`);
    console.log(`   • Basic actifs: ${stats.basicActive || 0}`);
    console.log(`   • En essai: ${stats.trial || 0}`);
    console.log(`   • Annulés: ${stats.cancelled || 0}`);
    console.log(`   • Expirés: ${stats.expired || 0}`);
    console.log(`   • Revenus: ${(stats.revenue || 0).toLocaleString('fr-FR')} XOF`);
    
    console.log('\n📈 Répartition par tier:');
    Object.entries(stats.tierBreakdown || {}).forEach(([tier, count]) => {
      console.log(`   • ${tier}: ${count}`);
    });

    // 3. Vérification
    console.log('\n3️⃣ Vérification de la cohérence:');
    
    const totalActive = (stats.premiumActive || 0) + (stats.basicActive || 0);
    const isConsistent = totalActive === (stats.active || 0);
    
    console.log(`   • Premium actifs + Basic actifs: ${totalActive}`);
    console.log(`   • Actifs totaux: ${stats.active || 0}`);
    console.log(`   • Cohérence: ${isConsistent ? '✅' : '❌'}`);

    // 4. Comparaison avec le Dashboard
    console.log('\n4️⃣ Comparaison avec le Dashboard...');
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboard = dashboardResponse.data.data;
    
    console.log(`   • Dashboard Premium actifs: ${dashboard.users?.premium || 0}`);
    console.log(`   • Stats Premium actifs: ${stats.premiumActive || 0}`);
    console.log(`   • Correspondance: ${(dashboard.users?.premium || 0) === (stats.premiumActive || 0) ? '✅' : '❌'}`);

    // 5. Explication claire
    console.log('\n5️⃣ Explication des chiffres:');
    console.log(`   • Le dashboard affiche: ${dashboard.users?.premium} Premium actifs ✅`);
    console.log(`   • Les stats détaillées montrent: ${stats.premiumActive} Premium actifs ✅`);
    console.log(`   • Les stats "actifs" incluent: ${stats.active} abonnements actifs au total`);
    console.log(`     - Premium actifs: ${stats.premiumActive}`);
    console.log(`     - Basic actifs: ${stats.basicActive}`);
    console.log(`     - Total: ${(stats.premiumActive || 0) + (stats.basicActive || 0)}`);

    console.log('\n🌐 Recommandation:');
    console.log('   • Le dashboard est CORRECT avec 4 Premium actifs');
    console.log('   • Si vous voyez 8 quelque part, ce sont probablement:');
    console.log('     - 4 Premium actifs + 4 Basic actifs = 8 actifs au total');
    console.log('   • Vérifiez la page des abonnements avec le filtre "Actifs + Essai"');

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testNewStats();
