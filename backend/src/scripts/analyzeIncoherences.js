const axios = require('axios');

async function analyzeIncoherences() {
  try {
    console.log('🔍 Analyse des incohérences dans l\'admin panel...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les données du dashboard
    console.log('2️⃣ Analyse des données du dashboard...');
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboardData = dashboardResponse.data.data;
    console.log('📊 Données Dashboard:');
    console.log(`   • Utilisateurs total: ${dashboardData.users?.total || 0}`);
    console.log(`   • Utilisateurs actifs: ${dashboardData.users?.active || 0}`);
    console.log(`   • Premium actifs: ${dashboardData.users?.premium || 0}`);
    console.log(`   • Nouveaux ce mois: ${dashboardData.users?.newThisMonth || 0}`);
    console.log(`   • Taux conversion: ${dashboardData.users?.conversionRate || 0}%\n`);

    // 3. Récupérer les données des utilisateurs
    console.log('3️⃣ Analyse des données des utilisateurs...');
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 50 }
    });
    
    const allUsers = usersResponse.data.data.users;
    
    // Filtrer les utilisateurs standards
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );
    
    // Filtrer les administrateurs
    const adminUsers = allUsers.filter(user => 
      user.isAdmin === true || 
      user.role === 'admin' || 
      user.role === 'super_admin' ||
      user.role === 'superadmin' ||
      user.segmentation?.segment === 'admin'
    );
    
    // Analyser les utilisateurs standards
    const activeStandardUsers = standardUsers.filter(user => user.isActive !== false);
    const premiumStandardUsers = standardUsers.filter(user => 
      user.isPremium === true || 
      user.subscription?.plan === 'premium' && 
      user.subscription?.status === 'active'
    );
    
    console.log('👥 Données Utilisateurs Standards:');
    console.log(`   • Total standards: ${standardUsers.length}`);
    console.log(`   • Standards actifs: ${activeStandardUsers.length}`);
    console.log(`   • Standards premium: ${premiumStandardUsers.length}`);
    
    console.log('\n🛡️ Données Administrateurs:');
    console.log(`   • Total admins: ${adminUsers.length}`);
    
    // 4. Analyser les transactions
    console.log('\n4️⃣ Analyse des transactions...');
    const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 100 }
    });
    
    const allTransactions = transactionsResponse.data.data.transactions || [];
    const completedTransactions = allTransactions.filter(tx => tx.status === 'completed');
    const pendingTransactions = allTransactions.filter(tx => tx.status === 'pending');
    
    console.log('💳 Données Transactions:');
    console.log(`   • Total transactions: ${allTransactions.length}`);
    console.log(`   • Transactions complétées: ${completedTransactions.length}`);
    console.log(`   • Transactions en attente: ${pendingTransactions.length}`);
    
    // 5. Identifier les incohérences
    console.log('\n🔍 ANALYSE DES INCOHÉRENCES:');
    
    let incoherences = [];
    
    // Incohérence 1: Dashboard vs Utilisateurs
    if (dashboardData.users?.total !== standardUsers.length) {
      incoherences.push({
        type: 'DASHBOARD_USERS_COUNT',
        dashboard: dashboardData.users?.total,
        users: standardUsers.length,
        description: 'Le dashboard affiche un nombre différent d\'utilisateurs que la page utilisateurs'
      });
    }
    
    // Incohérence 2: Dashboard vs Utilisateurs actifs
    if (dashboardData.users?.active !== activeStandardUsers.length) {
      incoherences.push({
        type: 'DASHBOARD_ACTIVE_COUNT',
        dashboard: dashboardData.users?.active,
        users: activeStandardUsers.length,
        description: 'Le dashboard affiche un nombre différent d\'utilisateurs actifs'
      });
    }
    
    // Incohérence 3: Dashboard vs Premium
    if (dashboardData.users?.premium !== premiumStandardUsers.length) {
      incoherences.push({
        type: 'DASHBOARD_PREMIUM_COUNT',
        dashboard: dashboardData.users?.premium,
        users: premiumStandardUsers.length,
        description: 'Le dashboard affiche un nombre différent d\'utilisateurs premium'
      });
    }
    
    // Incohérence 4: Utilisateurs premium vs abonnements
    const usersWithActivePremiumSubscription = standardUsers.filter(user => 
      user.subscription?.plan === 'premium' && user.subscription?.status === 'active'
    );
    
    if (premiumStandardUsers.length !== usersWithActivePremiumSubscription.length) {
      incoherences.push({
        type: 'PREMIUM_FLAG_INCONSISTENCY',
        premiumFlag: premiumStandardUsers.length,
        activeSubscription: usersWithActivePremiumSubscription.length,
        description: 'Incohérence entre le flag isPremium et le statut d\'abonnement'
      });
    }
    
    // Afficher les résultats
    if (incoherences.length === 0) {
      console.log('✅ Aucune incohérence détectée !');
    } else {
      console.log(`❌ ${incoherences.length} incohérence(s) détectée(s):`);
      incoherences.forEach((inc, index) => {
        console.log(`\n   ${index + 1}. ${inc.type}`);
        console.log(`      Description: ${inc.description}`);
        console.log(`      Dashboard: ${inc.dashboard || inc.premiumFlag}`);
        console.log(`      Réel: ${inc.users || inc.activeSubscription}`);
      });
    }
    
    // 6. Statistiques détaillées
    console.log('\n📈 STATISTIQUES DÉTAILLÉES:');
    console.log('\n👥 Utilisateurs Standards par statut:');
    const statusCounts = {};
    standardUsers.forEach(user => {
      const status = user.isActive !== false ? 'Actif' : 'Inactif';
      statusCounts[status] = (statusCounts[status] || 0) + 1;
    });
    Object.entries(statusCounts).forEach(([status, count]) => {
      console.log(`   • ${status}: ${count}`);
    });
    
    console.log('\n💳 Utilisateurs Standards par abonnement:');
    const subscriptionCounts = {};
    standardUsers.forEach(user => {
      const plan = user.subscription?.plan || 'unknown';
      const status = user.subscription?.status || 'unknown';
      const key = `${plan} (${status})`;
      subscriptionCounts[key] = (subscriptionCounts[key] || 0) + 1;
    });
    Object.entries(subscriptionCounts).forEach(([key, count]) => {
      console.log(`   • ${key}: ${count}`);
    });
    
    console.log('\n🏢 Utilisateurs Standards par segment:');
    const segmentCounts = {};
    standardUsers.forEach(user => {
      const segment = user.segmentation?.segment || 'unknown';
      segmentCounts[segment] = (segmentCounts[segment] || 0) + 1;
    });
    Object.entries(segmentCounts).forEach(([segment, count]) => {
      console.log(`   • ${segment}: ${count}`);
    });

    console.log('\n🏁 Analyse terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

analyzeIncoherences();
