const axios = require('axios');

async function testAdminActionsFixed() {
  try {
    console.log('🔍 Test des actions de gestion des administrateurs (CORRIGÉ)...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer la liste des administrateurs (depuis users)
    console.log('2️⃣ Récupération de la liste des administrateurs...');
    
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const allUsers = usersResponse.data.data.users || [];
    const adminUsers = allUsers.filter(user => 
      user.isAdmin === true || 
      user.role === 'admin' || 
      user.role === 'super_admin' ||
      user.role === 'superadmin' ||
      user.segmentation?.segment === 'admin'
    );
    
    console.log(`📊 Utilisateurs totaux: ${allUsers.length}`);
    console.log(`📊 Administrateurs: ${adminUsers.length}`);
    
    if (adminUsers.length === 0) {
      console.log('❌ Aucun administrateur trouvé pour tester les actions');
      return;
    }

    // Sélectionner le premier admin (sauf l'admin courant)
    const testAdmin = adminUsers.find(admin => admin.email !== 'admin@fintrace.ci') || adminUsers[0];
    console.log(`📋 Admin sélectionné pour les tests: ${testAdmin.email || testAdmin.profile?.email || 'No email'}`);
    console.log(`   • ID: ${testAdmin.uid}`);
    console.log(`   • Rôle: ${testAdmin.role}`);
    console.log(`   • isAdmin: ${testAdmin.isAdmin}`);
    console.log(`   • isActive: ${testAdmin.isActive}`);

    // 3. Test de la suspension (utilisant usersApi)
    console.log('\n3️⃣ Test de la suspension...');
    
    try {
      const suspendResponse = await axios.put(`http://localhost:3000/api/users/${testAdmin.uid}`, 
        { isActive: false },
        { headers: { 'Authorization': `Bearer ${token}` } }
      );
      
      console.log('✅ Suspension réussie !');
      console.log(`   • Statut mis à jour: ${suspendResponse.data.data.isActive}`);
      
    } catch (suspendError) {
      console.log('❌ Erreur lors de la suspension:');
      if (suspendError.response) {
        console.log(`   • Status: ${suspendError.response.status}`);
        console.log(`   • Message: ${suspendError.response.data.message}`);
      } else {
        console.log(`   • Erreur: ${suspendError.message}`);
      }
    }

    // 4. Test de la réactivation
    console.log('\n4️⃣ Test de la réactivation...');
    
    try {
      const activateResponse = await axios.put(`http://localhost:3000/api/users/${testAdmin.uid}`, 
        { isActive: true },
        { headers: { 'Authorization': `Bearer ${token}` } }
      );
      
      console.log('✅ Réactivation réussie !');
      console.log(`   • Statut mis à jour: ${activateResponse.data.data.isActive}`);
      
    } catch (activateError) {
      console.log('❌ Erreur lors de la réactivation:');
      if (activateError.response) {
        console.log(`   • Status: ${activateError.response.status}`);
        console.log(`   • Message: ${activateError.response.data.message}`);
      } else {
        console.log(`   • Erreur: ${activateError.message}`);
      }
    }

    // 5. Test de la consultation du profil
    console.log('\n5️⃣ Test de la consultation du profil...');
    
    try {
      const profileResponse = await axios.get(`http://localhost:3000/api/users/${testAdmin.uid}`, {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      console.log('✅ Profil consulté avec succès !');
      console.log(`   • Email: ${profileResponse.data.data.email || profileResponse.data.data.profile?.email}`);
      console.log(`   • Rôle: ${profileResponse.data.data.role}`);
      console.log(`   • isAdmin: ${profileResponse.data.data.isAdmin}`);
      console.log(`   • isActive: ${profileResponse.data.data.isActive}`);
      
    } catch (profileError) {
      console.log('❌ Erreur lors de la consultation du profil:');
      if (profileError.response) {
        console.log(`   • Status: ${profileError.response.status}`);
        console.log(`   • Message: ${profileError.response.data.message}`);
      } else {
        console.log(`   • Erreur: ${profileError.message}`);
      }
    }

    // 6. Test de la révocation (si ce n'est pas le seul admin)
    if (adminUsers.length > 1) {
      console.log('\n6️⃣ Test de la révocation des droits admin...');
      
      try {
        const revokeResponse = await axios.put(`http://localhost:3000/api/users/${testAdmin.uid}`, 
          { isAdmin: false, role: 'user', segmentation: { segment: 'user' } },
          { headers: { 'Authorization': `Bearer ${token}` } }
        );
        
        console.log('✅ Révocation réussie !');
        console.log(`   • isAdmin mis à jour: ${revokeResponse.data.data.isAdmin}`);
        console.log(`   • Rôle mis à jour: ${revokeResponse.data.data.role}`);
        
        // Restaurer les droits admin
        console.log('\n   🔄 Restauration des droits admin...');
        await axios.put(`http://localhost:3000/api/users/${testAdmin.uid}`, 
          { isAdmin: true, role: testAdmin.role || 'admin', segmentation: { segment: 'admin' } },
          { headers: { 'Authorization': `Bearer ${token}` } }
        );
        console.log('✅ Droits admin restaurés !');
        
      } catch (revokeError) {
        console.log('❌ Erreur lors de la révocation:');
        if (revokeError.response) {
          console.log(`   • Status: ${revokeError.response.status}`);
          console.log(`   • Message: ${revokeError.response.data.message}`);
        } else {
          console.log(`   • Erreur: ${revokeError.message}`);
        }
      }
    } else {
      console.log('\n6️⃣ ⚠️  Test de révocation ignoré (seul admin disponible)');
    }

    // 7. Vérification finale
    console.log('\n7️⃣ Vérification finale...');
    
    const finalUsersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const finalAdminUsers = finalUsersResponse.data.data.users.filter(user => 
      user.isAdmin === true || 
      user.role === 'admin' || 
      user.role === 'super_admin' ||
      user.role === 'superadmin' ||
      user.segmentation?.segment === 'admin'
    );
    
    const finalTestAdmin = finalAdminUsers.find(admin => admin.uid === testAdmin.uid);
    
    if (finalTestAdmin) {
      console.log('✅ Admin final trouvé:');
      console.log(`   • Email: ${finalTestAdmin.email || finalTestAdmin.profile?.email || 'N/A'}`);
      console.log(`   • Rôle: ${finalTestAdmin.role}`);
      console.log(`   • isAdmin: ${finalTestAdmin.isAdmin}`);
      console.log(`   • isActive: ${finalTestAdmin.isActive}`);
    } else {
      console.log('❌ Admin final non trouvé');
    }

    console.log('\n🎯 Résumé des corrections:');
    console.log('   • Actions utilisent maintenant usersApi.update() au lieu de adminApi.update()');
    console.log('   • Suspension: isActive: false');
    console.log('   • Réactivation: isActive: true');
    console.log('   • Révocation: isAdmin: false, role: user, segmentation: { segment: user }');
    console.log('   • Suppression: usersApi.remove()');

    console.log('\n🌐 Test frontend:');
    console.log('   • Page administrateurs: http://localhost:8080/admins');
    console.log('   • Actions disponibles: Voir profil, Suspendre, Réactiver, Révoquer, Supprimer');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testAdminActionsFixed();
