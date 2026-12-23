const axios = require('axios');

async function diagnoseDashboardSync() {
  try {
    console.log('🔍 Diagnostic de synchronisation du Dashboard...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Vérifier l'API dashboard
    console.log('2️⃣ Vérification API Dashboard...');
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboard = dashboardResponse.data.data;
    console.log('📊 Données API Dashboard actuelles:');
    console.log(`   • Utilisateurs total: ${dashboard.users?.total || 0}`);
    console.log(`   • Utilisateurs actifs: ${dashboard.users?.active || 0}`);
    console.log(`   • Utilisateurs premium: ${dashboard.users?.premium || 0}`);
    console.log(`   • Utilisateurs suspendus: ${dashboard.users?.suspended || 0}`);
    console.log(`   • Croissance: ${dashboard.users?.growth || 'N/A'}`);
    console.log(`   • Taux conversion: ${dashboard.users?.conversionRate || 0}%`);
    
    console.log(`   • Revenus totaux: ${(dashboard.business?.totalRevenue || 0).toLocaleString('fr-FR')} XOF`);
    console.log(`   • Revenus 30j: ${(dashboard.business?.revenue30d || 0).toLocaleString('fr-FR')} XOF`);
    console.log(`   • Volume total: ${dashboard.business?.totalVolume || 0}`);
    console.log(`   • Moyenne tx/utilisateur: ${dashboard.business?.avgTransactionsPerUser || 0}`);
    
    console.log(`   • Transactions totales: ${dashboard.transactions?.total || 0}`);
    console.log(`   • Transactions aujourd'hui: ${dashboard.transactions?.today || 0}`);
    
    console.log(`   • Taux engagement: ${dashboard.trends?.engagementRate || 'N/A'}`);
    console.log(`   • Croissance utilisateurs: ${dashboard.trends?.userGrowth || 'N/A'}`);
    console.log(`   • Croissance revenus: ${dashboard.trends?.revenueGrowth || 'N/A'}`);

    // 3. Vérifier le timestamp
    console.log('\n3️⃣ Vérification du timestamp:');
    const apiTimestamp = dashboard.timestamp;
    const now = new Date().toISOString();
    console.log(`   • API timestamp: ${apiTimestamp}`);
    console.log(`   • Heure actuelle: ${now}`);
    
    const apiDate = new Date(apiTimestamp);
    const nowDate = new Date(now);
    const diffMinutes = (nowDate - apiDate) / (1000 * 60);
    console.log(`   • Différence: ${diffMinutes.toFixed(1)} minutes`);
    
    if (diffMinutes > 5) {
      console.log('   ⚠️  L\'API semble avoir des données anciennes');
    } else {
      console.log('   ✅ L\'API semble à jour');
    }

    // 4. Vérifier les données brutes des utilisateurs
    console.log('\n4️⃣ Vérification des données brutes...');
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 50 }
    });
    
    const allUsers = usersResponse.data.data.users;
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );
    
    const realStats = {
      total: standardUsers.length,
      active: standardUsers.filter(user => user.isActive !== false).length,
      premium: standardUsers.filter(user => 
        user.subscription?.plan === 'premium' && user.subscription?.status === 'active'
      ).length,
      suspended: standardUsers.filter(user => user.isActive === false).length
    };
    
    console.log('📊 Données réelles des utilisateurs:');
    console.log(`   • Total: ${realStats.total}`);
    console.log(`   • Actifs: ${realStats.active}`);
    console.log(`   • Premium: ${realStats.premium}`);
    console.log(`   • Suspendus: ${realStats.suspended}`);

    // 5. Comparaison
    console.log('\n5️⃣ Comparaison API vs Réalité:');
    const comparisons = [
      { name: 'Total utilisateurs', api: dashboard.users?.total || 0, real: realStats.total },
      { name: 'Utilisateurs actifs', api: dashboard.users?.active || 0, real: realStats.active },
      { name: 'Utilisateurs premium', api: dashboard.users?.premium || 0, real: realStats.premium },
      { name: 'Utilisateurs suspendus', api: dashboard.users?.suspended || 0, real: realStats.suspended }
    ];
    
    let hasInconsistencies = false;
    comparisons.forEach(comp => {
      const status = comp.api === comp.real ? '✅' : '❌';
      console.log(`   ${status} ${comp.name}: API=${comp.api}, Réel=${comp.real}`);
      if (comp.api !== comp.real) hasInconsistencies = true;
    });

    // 6. Vérifier les transactions
    console.log('\n6️⃣ Vérification des transactions...');
    const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    
    const allTransactions = transactionsResponse.data.data.transactions || [];
    const realTransactionStats = {
      total: allTransactions.length,
      today: allTransactions.filter(tx => {
        const txDate = new Date(tx.date);
        const today = new Date();
        const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        const todayEnd = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1);
        return txDate >= todayStart && txDate < todayEnd;
      }).length
    };
    
    console.log('📊 Données réelles des transactions:');
    console.log(`   • Total: ${realTransactionStats.total}`);
    console.log(`   • Aujourd\'hui: ${realTransactionStats.today}`);

    const transactionComparisons = [
      { name: 'Transactions totales', api: dashboard.transactions?.total || 0, real: realTransactionStats.total },
      { name: 'Transactions aujourd\'hui', api: dashboard.transactions?.today || 0, real: realTransactionStats.today }
    ];
    
    transactionComparisons.forEach(comp => {
      const status = comp.api === comp.real ? '✅' : '❌';
      console.log(`   ${status} ${comp.name}: API=${comp.api}, Réel=${comp.real}`);
      if (comp.api !== comp.real) hasInconsistencies = true;
    });

    // 7. Diagnostic final
    console.log('\n7️⃣ Diagnostic final:');
    if (hasInconsistencies) {
      console.log('❌ INCONSISTENCES DÉTECTÉES:');
      console.log('   • Problème de synchronisation entre API et données réelles');
      console.log('   • Possibles causes:');
      console.log('     - Cache du navigateur');
      console.log('     - Cache de l\'API');
      console.log('     - Données non mises à jour dans l\'API');
      console.log('   • Solutions recommandées:');
      console.log('     1. Vider le cache du navigateur');
      console.log('     2. Redémarrer le backend');
      console.log('     3. Forcer le rafraîchissement de la page');
    } else {
      console.log('✅ AUCUNE INCONSISTENCE DÉTECTÉE');
      console.log('   • API et données réelles sont synchronisées');
      console.log('   • Problème probablement côté frontend (cache navigateur)');
    }

    console.log('\n🌐 Actions recommandées:');
    console.log('1. Vider le cache du navigateur (Ctrl+F5 ou Ctrl+Shift+R)');
    console.log('2. Redémarrer le backend si les inconsistences persistent');
    console.log('3. Vérifier les logs du backend pour d\'éventuelles erreurs');
    console.log('4. Tester l\'API directement avec curl ou Postman');

    console.log('\n🏁 Diagnostic terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

diagnoseDashboardSync();
