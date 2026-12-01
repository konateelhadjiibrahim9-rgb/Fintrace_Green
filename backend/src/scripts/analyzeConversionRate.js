const axios = require('axios');

async function analyzeConversionRate() {
  try {
    console.log('🔍 Analyse du taux de conversion...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les utilisateurs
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

    const totalUsers = standardUsers.length;
    const premiumUsers = standardUsers.filter(user => 
      user.subscription?.plan === 'premium' && user.subscription?.status === 'active'
    ).length;
    
    console.log('📊 Analyse du taux de conversion:');
    console.log(`   • Total utilisateurs standards: ${totalUsers}`);
    console.log(`   • Utilisateurs premium: ${premiumUsers}`);
    
    // Calculer le vrai taux de conversion
    const realConversionRate = totalUsers > 0 ? ((premiumUsers / totalUsers) * 100).toFixed(1) : 0;
    console.log(`   • Taux de conversion réel: ${realConversionRate}%`);
    
    // 3. Récupérer le dashboard
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboardData = dashboardResponse.data.data;
    const dashboardConversionRate = dashboardData.users?.conversionRate || 0;
    
    console.log(`   • Taux de conversion dashboard: ${dashboardConversionRate}%`);
    
    // 4. Analyser l'incohérence
    if (parseFloat(dashboardConversionRate) !== parseFloat(realConversionRate)) {
      console.log('\n❌ INCOHÉRENCE DÉTECTÉE:');
      console.log(`   Dashboard: ${dashboardConversionRate}%`);
      console.log(`   Réel: ${realConversionRate}%`);
      console.log(`   Différence: ${Math.abs(parseFloat(dashboardConversionRate) - parseFloat(realConversionRate))}%`);
      
      console.log('\n🔧 Correction nécessaire dans analyticsControllerSimple.js');
    } else {
      console.log('\n✅ Taux de conversion cohérent !');
    }

    // 5. Analyser les "nouveaux ce mois"
    const dashboardNewThisMonth = dashboardData.users?.newThisMonth || 0;
    console.log('\n📅 Analyse des "nouveaux ce mois":');
    console.log(`   • Dashboard: ${dashboardNewThisMonth}`);
    console.log(`   • Réel: Données non disponibles (simulées)`);
    
    if (dashboardNewThisMonth > totalUsers) {
      console.log('   ⚠️  Le nombre de nouveaux ce mois semble irréaliste');
    }

    console.log('\n🏁 Analyse terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

analyzeConversionRate();
