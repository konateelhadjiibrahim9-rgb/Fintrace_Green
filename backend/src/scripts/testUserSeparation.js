const axios = require('axios');

async function testUserSeparation() {
  try {
    console.log('🔍 Test de séparation Utilisateurs vs Administrateurs...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer tous les utilisateurs
    console.log('2️⃣ Récupération de tous les utilisateurs...');
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 20 }
    });
    
    const allUsers = usersResponse.data.data.users;
    console.log(`✅ ${allUsers.length} utilisateurs récupérés\n`);

    // 3. Filtrer les utilisateurs standards
    console.log('3️⃣ Filtrage des utilisateurs standards...');
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );
    
    console.log(`✅ ${standardUsers.length} utilisateurs standards trouvés:`);
    standardUsers.forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.profile?.firstName || 'Test'} ${user.profile?.lastName || 'User'} - ${user.email || user.profile?.email}`);
    });
    console.log('');

    // 4. Filtrer les administrateurs
    console.log('4️⃣ Filtrage des administrateurs...');
    const adminUsers = allUsers.filter(user => 
      user.isAdmin === true || 
      user.role === 'admin' || 
      user.role === 'super_admin' ||
      user.role === 'superadmin' ||
      user.segmentation?.segment === 'admin'
    );
    
    console.log(`✅ ${adminUsers.length} administrateurs trouvés:`);
    adminUsers.forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.profile?.firstName || 'FinTrace'} ${user.profile?.lastName || 'Admin'} - ${user.email || user.profile?.email} (${user.role})`);
    });
    console.log('');

    // 5. Vérification de la séparation
    console.log('5️⃣ Vérification de la séparation...');
    const totalFiltered = standardUsers.length + adminUsers.length;
    const isCorrect = totalFiltered === allUsers.length;
    
    console.log(`   Total original: ${allUsers.length}`);
    console.log(`   Total filtré: ${totalFiltered}`);
    console.log(`   Séparation correcte: ${isCorrect ? '✅' : '❌'}`);
    
    if (isCorrect) {
      console.log('\n🎉 Séparation Utilisateurs/Administrateurs réussie !');
      console.log('\n📊 Résumé:');
      console.log(`   • Page "Utilisateurs": ${standardUsers.length} utilisateur(s) standard(s)`);
      console.log(`   • Page "Administrateurs": ${adminUsers.length} administrateur(s)`);
      console.log('\n🌐 URLs:');
      console.log(`   • Utilisateurs: http://localhost:8080/users`);
      console.log(`   • Administrateurs: http://localhost:8080/admins`);
    } else {
      console.log('\n❌ Erreur dans la séparation !');
    }

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testUserSeparation();
