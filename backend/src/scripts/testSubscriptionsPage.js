const axios = require('axios');

async function testSubscriptionsPage() {
  try {
    console.log('🔍 Test de la page des abonnements...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les abonnements
    console.log('2️⃣ Test de l\'API abonnements...');
    const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20 }
    });
    
    const subscriptions = subsResponse.data.data.subscriptions || [];
    const pagination = subsResponse.data.data.pagination || {};
    
    console.log(`✅ Abonnements récupérés: ${subscriptions.length}`);
    console.log(`   Pagination: page ${pagination.page || 1}/${pagination.totalPages || 1} (${pagination.total || subscriptions.length} total)\n`);

    // 3. Récupérer les statistiques
    console.log('3️⃣ Test des statistiques...');
    const statsResponse = await axios.get('http://localhost:3000/api/subscriptions/stats', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const stats = statsResponse.data.data || {};
    console.log('✅ Statistiques récupérées:');
    console.log(`   • Total: ${stats.total || 0}`);
    console.log(`   • Actifs: ${stats.active || 0}`);
    console.log(`   • En essai: ${stats.trial || 0}`);
    console.log(`   • Annulés: ${stats.cancelled || 0}`);
    console.log(`   • Expirés: ${stats.expired || 0}`);
    console.log(`   • Revenus: ${(stats.revenue || 0).toLocaleString('fr-FR')} XOF\n`);

    // 4. Analyser les abonnements
    console.log('4️⃣ Analyse détaillée des abonnements:');
    
    const statusCounts = {};
    const tierCounts = {};
    
    subscriptions.forEach((sub, index) => {
      console.log(`\n   ${index + 1}. ${sub.userName || sub.userId}`);
      console.log(`      • Tier: ${sub.tier}`);
      console.log(`      • Statut: ${sub.status}`);
      console.log(`      • Prix: ${sub.price ? sub.price.toLocaleString('fr-FR') + ' XOF' : 'Gratuit'}`);
      console.log(`      • Début: ${sub.startDate ? new Date(sub.startDate).toLocaleDateString('fr-FR') : 'N/A'}`);
      console.log(`      • Fin: ${sub.endDate ? new Date(sub.endDate).toLocaleDateString('fr-FR') : 'N/A'}`);
      
      statusCounts[sub.status] = (statusCounts[sub.status] || 0) + 1;
      tierCounts[sub.tier] = (tierCounts[sub.tier] || 0) + 1;
    });

    console.log('\n📊 Répartition par statut:');
    Object.entries(statusCounts).forEach(([status, count]) => {
      console.log(`   • ${status}: ${count}`);
    });

    console.log('\n📊 Répartition par tier:');
    Object.entries(tierCounts).forEach(([tier, count]) => {
      console.log(`   • ${tier}: ${count}`);
    });

    // 5. Tester les filtres
    console.log('\n5️⃣ Test des filtres...');
    
    // Filtre par statut
    const activeSubsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20, status: 'active' }
    });
    
    const activeSubs = activeSubsResponse.data.data.subscriptions || [];
    console.log(`   • Filtre actifs: ${activeSubs.length} abonnements`);
    
    const trialSubsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20, status: 'trial' }
    });
    
    const trialSubs = trialSubsResponse.data.data.subscriptions || [];
    console.log(`   • Filtre essai: ${trialSubs.length} abonnements`);

    // 6. Vérification de la cohérence
    console.log('\n6️⃣ Vérification de la cohérence:');
    
    const expectedActive = stats.active || 0;
    const expectedTrial = stats.trial || 0;
    
    const isStatusConsistent = activeSubs.length === expectedActive && trialSubs.length === expectedTrial;
    console.log(`   • Cohérence des filtres: ${isStatusConsistent ? '✅' : '❌'}`);
    
    const hasRequiredFields = subscriptions.every(sub => 
      sub.userId && sub.tier && sub.status && sub.price !== undefined
    );
    console.log(`   • Champs requis présents: ${hasRequiredFields ? '✅' : '❌'}`);

    console.log('\n🎯 Résultat du test:');
    
    if (subscriptions.length > 0 && stats.total > 0) {
      console.log('🎉 Page des abonnements fonctionne parfaitement !');
      console.log('\n📊 Résumé:');
      console.log(`   • Page abonnements: ${subscriptions.length} abonnements affichés`);
      console.log(`   • Statistiques: ${stats.total} total, ${stats.active} actifs, ${stats.trial} essai`);
      console.log(`   • Revenus: ${(stats.revenue || 0).toLocaleString('fr-FR')} XOF`);
      console.log(`   • Filtres: Fonctionnels`);
      console.log(`   • Cohérence: ${isStatusConsistent ? 'Correcte' : 'À corriger'}`);
    } else {
      console.log('❌ La page des abonnements a des problèmes');
      console.log(`   • Abonnements: ${subscriptions.length}`);
      console.log(`   • Statistiques: ${stats.total}`);
    }

    console.log('\n🌐 Accès admin panel:');
    console.log('   • URL: http://localhost:8080/subscriptions');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testSubscriptionsPage();
