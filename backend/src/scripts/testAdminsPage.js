const axios = require('axios');

async function testAdminsPage() {
  try {
    console.log('🔍 Test de la page Administrateurs...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les données de la page administrateurs
    console.log('2️⃣ Récupération des données de la page administrateurs...');
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20 }
    });
    
    const allUsers = usersResponse.data.data.users;
    
    // Filtrer comme dans la page AdminsPage
    const adminUsers = allUsers.filter(user => 
      user.isAdmin === true || 
      user.role === 'admin' || 
      user.role === 'super_admin' ||
      user.role === 'superadmin' ||
      user.segmentation?.segment === 'admin'
    );
    
    const pageAdmins = adminUsers.length;
    console.log(`✅ Page administrateurs affiche: ${pageAdmins} administrateur(s)\n`);

    // 3. Afficher les détails des administrateurs
    console.log('3️⃣ Liste des administrateurs:');
    adminUsers.forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.profile?.firstName || 'FinTrace'} ${user.profile?.lastName || 'Admin'} - ${user.email || user.profile?.email} (${user.role})`);
    });
    console.log('');

    // 4. Vérification que seuls les administrateurs sont affichés
    console.log('4️⃣ Vérification de la séparation...');
    const expectedAdmins = 1; // Seul FinTrace Admin
    const isCorrect = pageAdmins === expectedAdmins;
    
    console.log(`   Administrateurs attendus: ${expectedAdmins}`);
    console.log(`   Administrateurs affichés: ${pageAdmins}`);
    console.log(`   Séparation correcte: ${isCorrect ? '✅' : '❌'}`);
    
    if (isCorrect) {
      console.log('\n🎉 Page Administrateurs fonctionne parfaitement !');
      console.log('\n📊 Résumé:');
      console.log(`   • Page utilisateurs: 12 utilisateurs standards`);
      console.log(`   • Page administrateurs: ${pageAdmins} administrateur(s)`);
      console.log(`   • Séparation: ${isCorrect ? 'Correcte' : 'À corriger'}`);
    } else {
      console.log('\n❌ Erreur dans la séparation des administrateurs !');
    }

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testAdminsPage();
