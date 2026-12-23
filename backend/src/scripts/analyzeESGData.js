const axios = require('axios');

async function analyzeESGData() {
  try {
    console.log('🔍 Analyse des données ESG...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les utilisateurs et leurs ESG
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

    // Calculer les vraies statistiques ESG
    let totalESGScores = 0;
    let validESGCount = 0;
    let totalCarbonFootprint = 0;
    let usersWithCarbonTracking = 0;
    
    standardUsers.forEach(user => {
      const esgScore = user.stats?.esgScore || user.esgPreferences?.esgScore || 0;
      const carbonFootprint = user.stats?.carbonFootprint || 0;
      const hasCarbonTracking = user.esgPreferences?.enableCarbonTracking === true;
      
      if (esgScore > 0) {
        totalESGScores += esgScore;
        validESGCount++;
      }
      
      totalCarbonFootprint += carbonFootprint;
      
      if (hasCarbonTracking) {
        usersWithCarbonTracking++;
      }
    });
    
    const avgESGScore = validESGCount > 0 ? (totalESGScores / validESGCount).toFixed(1) : 0;
    
    console.log('📊 Statistiques ESG Réelles:');
    console.log(`   • Total scores ESG: ${totalESGScores}`);
    console.log(`   • Scores valides: ${validESGCount}`);
    console.log(`   • Score ESG moyen: ${avgESGScore}`);
    console.log(`   • Carbone total: ${totalCarbonFootprint.toFixed(1)} kg CO2`);
    console.log(`   • Utilisateurs avec tracking carbone: ${usersWithCarbonTracking}/${standardUsers.length}`);
    
    // 3. Récupérer le dashboard
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboardData = dashboardResponse.data.data;
    const dashboardESG = dashboardData.esg || {};
    
    console.log('\n📊 Données ESG Dashboard:');
    console.log(`   • Total scores: ${dashboardESG.totalScores || 0}`);
    console.log(`   • Score moyen: ${dashboardESG.averageScore || 0}`);
    console.log(`   • Carbone offset: ${dashboardESG.carbonOffset || 0}`);
    console.log(`   • Objectifs atteints: ${dashboardESG.goalsAchieved || 0}`);
    
    // 4. Analyser les incohérences
    console.log('\n🔍 ANALYSE DES INCOHÉRENCES ESG:');
    
    let incoherences = [];
    
    if (dashboardESG.totalScores !== validESGCount) {
      incoherences.push({
        type: 'ESG_TOTAL_SCORES',
        dashboard: dashboardESG.totalScores,
        real: validESGCount,
        description: 'Le nombre total de scores ESG est incorrect'
      });
    }
    
    if (Math.abs(parseFloat(dashboardESG.averageScore) - parseFloat(avgESGScore)) > 1) {
      incoherences.push({
        type: 'ESG_AVERAGE_SCORE',
        dashboard: dashboardESG.averageScore,
        real: avgESGScore,
        description: 'Le score ESG moyen est incorrect'
      });
    }
    
    if ((dashboardESG.carbonOffset || 0) === 0) {
      console.log('   ⚠️  Carbone offset: Données simulées (normal pour le moment)');
    }
    
    if ((dashboardESG.goalsAchieved || 0) === 0) {
      console.log('   ⚠️  Objectifs atteints: Données simulées (normal pour le moment)');
    }
    
    if (incoherences.length === 0) {
      console.log('✅ Données ESG cohérentes !');
    } else {
      console.log(`❌ ${incoherences.length} incohérence(s) ESG détectée(s):`);
      incoherences.forEach((inc, index) => {
        console.log(`\n   ${index + 1}. ${inc.type}`);
        console.log(`      Description: ${inc.description}`);
        console.log(`      Dashboard: ${inc.dashboard}`);
        console.log(`      Réel: ${inc.real}`);
      });
    }
    
    // 5. Suggestions d'amélioration
    console.log('\n💡 Suggestions d\'amélioration:');
    
    if (validESGCount < standardUsers.length) {
      const missingESG = standardUsers.length - validESGCount;
      console.log(`   • ${missingESG} utilisateur(s) sans score ESG`);
    }
    
    if (usersWithCarbonTracking < standardUsers.length) {
      const noTracking = standardUsers.length - usersWithCarbonTracking;
      console.log(`   • ${noTracking} utilisateur(s) sans tracking carbone`);
    }
    
    console.log('\n🏁 Analyse terminée');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

analyzeESGData();
