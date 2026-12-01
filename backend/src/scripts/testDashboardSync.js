const axios = require('axios');

async function testDashboardSync() {
  try {
    console.log('🔍 Test de synchronisation Dashboard vs Page Utilisateurs...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les données du dashboard
    console.log('2️⃣ Récupération des données du dashboard...');
    const dashboardResponse = await axios.get('http://localhost:3000/api/analytics/dashboard', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const dashboardUsers = dashboardResponse.data.data.users.total;
    console.log(`✅ Dashboard affiche: ${dashboardUsers} utilisateurs\n`);

    // 3. Récupérer les données de la page utilisateurs
    console.log('3️⃣ Récupération des données de la page utilisateurs...');
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20 }
    });
    
    const allUsers = usersResponse.data.data.users;
    
    // Filtrer comme dans la page UsersPage
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );
    
    const pageUsers = standardUsers.length;
    console.log(`✅ Page utilisateurs affiche: ${pageUsers} utilisateurs\n`);

    // 4. Vérification de la synchronisation
    console.log('4️⃣ Vérification de la synchronisation...');
    const isSynced = dashboardUsers === pageUsers;
    
    console.log(`   Dashboard: ${dashboardUsers} utilisateurs`);
    console.log(`   Page utilisateurs: ${pageUsers} utilisateurs`);
    console.log(`   Synchronisation: ${isSynced ? '✅' : '❌'}`);
    
    if (isSynced) {
      console.log('\n🎉 Synchronisation Dashboard/Page Utilisateurs réussie !');
      console.log('\n📊 Détails:');
      console.log(`   • Dashboard: ${dashboardUsers} utilisateurs standards`);
      console.log(`   • Page utilisateurs: ${pageUsers} utilisateurs standards`);
      console.log(`   • Cohérence: ${isSynced ? 'Parfaite' : 'À corriger'}`);
    } else {
      console.log('\n❌ Erreur de synchronisation !');
      console.log(`   Différence: ${Math.abs(dashboardUsers - pageUsers)} utilisateur(s)`);
    }

    // 5. Afficher les utilisateurs pour vérification
    console.log('\n5️⃣ Liste des utilisateurs standards:');
    standardUsers.forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.profile?.firstName || 'Test'} ${user.profile?.lastName || 'User'} - ${user.email || user.profile?.email}`);
    });

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testDashboardSync();
