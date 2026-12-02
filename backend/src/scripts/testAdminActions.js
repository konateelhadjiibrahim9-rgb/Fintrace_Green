const axios = require('axios');

async function testAdminActions() {
  try {
    console.log('🔍 Test des actions de gestion des administrateurs...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer la liste des administrateurs
    console.log('2️⃣ Récupération de la liste des administrateurs...');
    
    const adminsResponse = await axios.get('http://localhost:3000/api/admin', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const admins = adminsResponse.data.data || [];
    console.log(`📊 Nombre d'administrateurs trouvés: ${admins.length}`);
    
    if (admins.length === 0) {
      console.log('❌ Aucun administrateur trouvé pour tester les actions');
      return;
    }

    // Sélectionner le premier admin (sauf l'admin courant)
    const testAdmin = admins.find(admin => admin.email !== 'admin@fintrace.ci') || admins[0];
    console.log(`📋 Admin sélectionné pour les tests: ${testAdmin.email || testAdmin.id}`);
    console.log(`   • ID: ${testAdmin.id}`);
    console.log(`   • Rôle: ${testAdmin.role}`);
    console.log(`   • Statut: ${testAdmin.status}`);

    // 3. Test de l'API update (suspension)
    console.log('\n3️⃣ Test de la suspension...');
    
    try {
      const suspendResponse = await axios.put(`http://localhost:3000/api/admin/${testAdmin.id}`, 
        { status: 'suspended' },
        { headers: { 'Authorization': `Bearer ${token}` } }
      );
      
      console.log('✅ Suspension réussie !');
      console.log(`   • Statut mis à jour: ${suspendResponse.data.data.status}`);
      
    } catch (suspendError) {
      console.log('❌ Erreur lors de la suspension:');
      if (suspendError.response) {
        console.log(`   • Status: ${suspendError.response.status}`);
        console.log(`   • Message: ${suspendError.response.data.message}`);
      } else {
        console.log(`   • Erreur: ${suspendError.message}`);
      }
    }

    // 4. Test de l'API update (réactivation)
    console.log('\n4️⃣ Test de la réactivation...');
    
    try {
      const activateResponse = await axios.put(`http://localhost:3000/api/admin/${testAdmin.id}`, 
        { status: 'active' },
        { headers: { 'Authorization': `Bearer ${token}` } }
      );
      
      console.log('✅ Réactivation réussie !');
      console.log(`   • Statut mis à jour: ${activateResponse.data.data.status}`);
      
    } catch (activateError) {
      console.log('❌ Erreur lors de la réactivation:');
      if (activateError.response) {
        console.log(`   • Status: ${activateError.response.status}`);
        console.log(`   • Message: ${activateError.response.data.message}`);
      } else {
        console.log(`   • Erreur: ${activateError.message}`);
      }
    }

    // 5. Test de la révocation (si ce n'est pas le seul admin)
    if (admins.length > 1) {
      console.log('\n5️⃣ Test de la révocation des droits admin...');
      
      try {
        const revokeResponse = await axios.put(`http://localhost:3000/api/admin/${testAdmin.id}`, 
          { role: 'user', status: 'active' },
          { headers: { 'Authorization': `Bearer ${token}` } }
        );
        
        console.log('✅ Révocation réussie !');
        console.log(`   • Rôle mis à jour: ${revokeResponse.data.data.role}`);
        
        // Restaurer le rôle admin
        console.log('\n   🔄 Restauration du rôle admin...');
        await axios.put(`http://localhost:3000/api/admin/${testAdmin.id}`, 
          { role: testAdmin.role || 'admin', status: 'active' },
          { headers: { 'Authorization': `Bearer ${token}` } }
        );
        console.log('✅ Rôle admin restauré !');
        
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
      console.log('\n5️⃣ ⚠️  Test de révocation ignoré (seul admin disponible)');
    }

    // 6. Test de la consultation du profil
    console.log('\n6️⃣ Test de la consultation du profil...');
    
    try {
      const profileResponse = await axios.get(`http://localhost:3000/api/admin/${testAdmin.id}`, {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      console.log('✅ Profil consulté avec succès !');
      console.log(`   • Email: ${profileResponse.data.data.email}`);
      console.log(`   • Rôle: ${profileResponse.data.data.role}`);
      console.log(`   • Statut: ${profileResponse.data.data.status}`);
      
    } catch (profileError) {
      console.log('❌ Erreur lors de la consultation du profil:');
      if (profileError.response) {
        console.log(`   • Status: ${profileError.response.status}`);
        console.log(`   • Message: ${profileError.response.data.message}`);
      } else {
        console.log(`   • Erreur: ${profileError.message}`);
      }
    }

    // 7. Vérification finale
    console.log('\n7️⃣ Vérification finale de la liste...');
    
    const finalAdminsResponse = await axios.get('http://localhost:3000/api/admin', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const finalAdmins = finalAdminsResponse.data.data || [];
    const finalTestAdmin = finalAdmins.find(admin => admin.id === testAdmin.id);
    
    if (finalTestAdmin) {
      console.log('✅ Admin final trouvé:');
      console.log(`   • Email: ${finalTestAdmin.email || 'N/A'}`);
      console.log(`   • Rôle: ${finalTestAdmin.role}`);
      console.log(`   • Statut: ${finalTestAdmin.status}`);
      console.log(`   • Actif: ${finalTestAdmin.isActive !== false ? 'Oui' : 'Non'}`);
    } else {
      console.log('❌ Admin final non trouvé');
    }

    console.log('\n🌐 Accès pour tester manuellement:');
    console.log('   • Page administrateurs: http://localhost:8080/admins');
    console.log('   • Actions disponibles: Voir profil, Suspendre, Réactiver, Révoquer, Supprimer');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testAdminActions();
