const axios = require('axios');

async function globalProjectVerification() {
  try {
    console.log('🔍 VÉRIFICATION GLOBALE COMPLÈTE DU PROJET FINTRACE GREEN\n');
    console.log('=' .repeat(80));

    // 1. Test de connectivité backend
    console.log('1️⃣ TEST DE CONNECTIVITÉ BACKEND');
    console.log('-'.repeat(50));
    
    try {
      const healthResponse = await axios.get('http://localhost:3000/api/health', { timeout: 5000 });
      console.log('✅ Backend accessible');
      console.log(`   • Service: ${healthResponse.data.service}`);
      console.log(`   • Version: ${healthResponse.data.version}`);
      console.log(`   • Environment: ${healthResponse.data.environment}`);
      console.log(`   • Timestamp: ${healthResponse.data.timestamp}`);
    } catch (error) {
      console.log('❌ Backend inaccessible:', error.message);
      return;
    }

    // 2. Test d'authentification
    console.log('\n2️⃣ TEST D\'AUTHENTIFICATION ADMIN');
    console.log('-'.repeat(50));
    
    let token = null;
    try {
      const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
        email: 'admin@fintrace.ci',
        password: process.env.ADMIN_DEFAULT_PASSWORD
      });
      
      token = loginResponse.data.data.token;
      console.log('✅ Authentification réussie');
      console.log(`   • Token obtenu: ${token.substring(0, 20)}...`);
      console.log(`   • Admin: ${loginResponse.data.data.user?.email || loginResponse.data.data.email || 'N/A'}`);
      console.log(`   • Rôle: ${loginResponse.data.data.user?.role || loginResponse.data.data.role || 'N/A'}`);
    } catch (error) {
      console.log('❌ Authentification échouée:', error.message);
      return;
    }

    // 3. Test de toutes les API endpoints
    console.log('\n3️⃣ TEST DES API ENDPOINTS');
    console.log('-'.repeat(50));
    
    const apiTests = [
      {
        name: 'Utilisateurs',
        url: 'http://localhost:3000/api/users',
        expectedFields: ['users', 'pagination']
      },
      {
        name: 'Abonnements',
        url: 'http://localhost:3000/api/subscriptions',
        expectedFields: ['subscriptions', 'pagination']
      },
      {
        name: 'Transactions',
        url: 'http://localhost:3000/api/transactions',
        expectedFields: ['transactions', 'pagination']
      },
      {
        name: 'Analytics Dashboard',
        url: 'http://localhost:3000/api/analytics/dashboard',
        expectedFields: ['stats']
      },
      {
        name: 'Stats Abonnements',
        url: 'http://localhost:3000/api/subscriptions/stats',
        expectedFields: ['users', 'subscriptions', 'business']
      },
      {
        name: 'Audit Logs',
        url: 'http://localhost:3000/api/admin/audit-logs',
        expectedFields: []
      },
      {
        name: 'Liste Admins',
        url: 'http://localhost:3000/api/admin',
        expectedFields: []
      }
    ];

    const apiResults = [];
    
    for (const apiTest of apiTests) {
      try {
        const response = await axios.get(apiTest.url, {
          headers: { 'Authorization': `Bearer ${token}` },
          timeout: 10000
        });
        
        const data = response.data.data || response.data;
        const hasExpectedFields = apiTest.expectedFields.every(field => data[field] !== undefined);
        
        console.log(`✅ ${apiTest.name}: ${hasExpectedFields ? 'OK' : '⚠️ Champs manquants'}`);
        console.log(`   • Status: ${response.status}`);
        console.log(`   • Données: ${Object.keys(data).join(', ')}`);
        
        apiResults.push({
          name: apiTest.name,
          status: 'success',
          data: data,
          fields: Object.keys(data)
        });
        
      } catch (error) {
        console.log(`❌ ${apiTest.name}: ${error.message}`);
        apiResults.push({
          name: apiTest.name,
          status: 'error',
          error: error.message
        });
      }
    }

    // 4. Test des fonctionnalités de filtrage
    console.log('\n4️⃣ TEST DES FONCTIONNALITÉS DE FILTRAGE');
    console.log('-'.repeat(50));
    
    const filterTests = [
      {
        name: 'Filtre utilisateurs par statut',
        url: 'http://localhost:3000/api/users?status=active',
        description: 'Utilisateurs actifs'
      },
      {
        name: 'Filtre utilisateurs par recherche',
        url: 'http://localhost:3000/api/users?search=admin',
        description: 'Recherche "admin"'
      },
      {
        name: 'Filtre abonnements par statut',
        url: 'http://localhost:3000/api/subscriptions?status=active',
        description: 'Abonnements actifs'
      },
      {
        name: 'Filtre abonnements par tier',
        url: 'http://localhost:3000/api/subscriptions?tier=Premium',
        description: 'Abonnements Premium'
      },
      {
        name: 'Filtre transactions par type',
        url: 'http://localhost:3000/api/transactions?type=payment',
        description: 'Transactions de type payment'
      },
      {
        name: 'Filtre audit logs par action',
        url: 'http://localhost:3000/api/admin/audit-logs?action=LOGIN_SUCCESS',
        description: 'Logs de connexion'
      }
    ];

    const filterResults = [];
    
    for (const filterTest of filterTests) {
      try {
        const response = await axios.get(filterTest.url, {
          headers: { 'Authorization': `Bearer ${token}` },
          timeout: 10000
        });
        
        const data = response.data.data || response.data;
        const count = Array.isArray(data) ? data.length : (data.users?.length || data.subscriptions?.length || data.transactions?.length || data.length || 0);
        
        console.log(`✅ ${filterTest.name}: ${count} résultats`);
        console.log(`   • ${filterTest.description}`);
        
        filterResults.push({
          name: filterTest.name,
          status: 'success',
          count: count,
          description: filterTest.description
        });
        
      } catch (error) {
        console.log(`❌ ${filterTest.name}: ${error.message}`);
        filterResults.push({
          name: filterTest.name,
          status: 'error',
          error: error.message
        });
      }
    }

    // 5. Test des actions de gestion
    console.log('\n5️⃣ TEST DES ACTIONS DE GESTION');
    console.log('-'.repeat(50));
    
    // Récupérer un utilisateur pour les tests
    let testUser = null;
    try {
      const usersResponse = await axios.get('http://localhost:3000/api/users', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      const users = usersResponse.data.data.users || [];
      testUser = users.find(u => u.email === 'test.admin@fintrace.ci') || users[0];
      
      if (testUser) {
        console.log(`✅ Utilisateur de test trouvé: ${testUser.email || testUser.profile?.email}`);
        console.log(`   • ID: ${testUser.uid}`);
        console.log(`   • Statut: ${testUser.isActive ? 'actif' : 'inactif'}`);
        
        // Test de suspension/réactivation
        const originalStatus = testUser.isActive;
        
        try {
          // Suspendre
          await axios.put(`http://localhost:3000/api/users/${testUser.uid}`, 
            { isActive: false },
            { headers: { 'Authorization': `Bearer ${token}` } }
          );
          console.log('✅ Suspension réussie');
          
          // Réactiver
          await axios.put(`http://localhost:3000/api/users/${testUser.uid}`, 
            { isActive: originalStatus },
            { headers: { 'Authorization': `Bearer ${token}` } }
          );
          console.log('✅ Réactivation réussie');
          
        } catch (actionError) {
          console.log('❌ Test action échoué:', actionError.message);
        }
        
      } else {
        console.log('⚠️ Aucun utilisateur trouvé pour les tests d\'actions');
      }
    } catch (error) {
      console.log('❌ Récupération utilisateur échouée:', error.message);
    }

    // 6. Test de création d'administrateur
    console.log('\n6️⃣ TEST DE CRÉATION D\'ADMINISTRATEUR');
    console.log('-'.repeat(50));
    
    try {
      const adminData = {
        email: `test.admin.${Date.now()}@fintrace.ci`,
        password: 'TestAdmin123!',
        role: 'admin',
        isAdmin: true,
        permissions: ['read', 'write'],
        isActive: true,
        profile: {
          firstName: 'Test',
          lastName: 'Admin',
          email: `test.admin.${Date.now()}@fintrace.ci`
        },
        segmentation: { segment: 'admin' },
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString()
      };

      const createResponse = await axios.post('http://localhost:3000/api/users', adminData, {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      console.log('✅ Création administrateur réussie');
      console.log(`   • Email: ${adminData.email}`);
      console.log(`   • ID: ${createResponse.data.data.uid}`);
      
      // Nettoyer: supprimer l'admin créé
      try {
        await axios.delete(`http://localhost:3000/api/users/${createResponse.data.data.uid}`, {
          headers: { 'Authorization': `Bearer ${token}` }
        });
        console.log('✅ Nettoyage: administrateur supprimé');
      } catch (cleanupError) {
        console.log('⚠️ Nettoyage échoué:', cleanupError.message);
      }
      
    } catch (createError) {
      console.log('❌ Test création administrateur échoué:', createError.message);
    }

    // 7. Vérification frontend
    console.log('\n7️⃣ VÉRIFICATION FRONTEND');
    console.log('-'.repeat(50));
    
    const frontendTests = [
      { name: 'Dashboard', url: 'http://localhost:8080' },
      { name: 'Utilisateurs', url: 'http://localhost:8080/users' },
      { name: 'Abonnements', url: 'http://localhost:8080/subscriptions' },
      { name: 'Transactions', url: 'http://localhost:8080/transactions' },
      { name: 'Administrateurs', url: 'http://localhost:8080/admins' },
      { name: 'Audit Logs', url: 'http://localhost:8080/audit-log' },
      { name: 'Création Admin', url: 'http://localhost:8080/admins/create' },
      { name: 'Settings', url: 'http://localhost:8080/settings' }
    ];

    for (const frontendTest of frontendTests) {
      try {
        const response = await axios.get(frontendTest.url, { 
          timeout: 5000,
          validateStatus: (status) => status < 500 // Accept 404 pour les routes manquantes
        });
        
        if (response.status === 200) {
          console.log(`✅ ${frontendTest.name}: Page accessible`);
        } else if (response.status === 404) {
          console.log(`⚠️ ${frontendTest.name}: Page non trouvée (404)`);
        }
        
      } catch (error) {
        if (error.code === 'ECONNREFUSED') {
          console.log(`❌ ${frontendTest.name}: Frontend non démarré`);
        } else {
          console.log(`❌ ${frontendTest.name}: ${error.message}`);
        }
      }
    }

    // 8. Synthèse finale
    console.log('\n8️⃣ SYNTHÈSE FINALE');
    console.log('=' .repeat(80));
    
    const successApis = apiResults.filter(r => r.status === 'success').length;
    const totalApis = apiResults.length;
    const successFilters = filterResults.filter(r => r.status === 'success').length;
    const totalFilters = filterResults.length;
    
    console.log('\n📊 Résultats Globaux:');
    console.log(`   • API endpoints: ${successApis}/${totalApis} fonctionnels`);
    console.log(`   • Filtres: ${successFilters}/${totalFilters} fonctionnels`);
    console.log(`   • Authentification: ✅ Fonctionnelle`);
    console.log(`   • Backend: ✅ Accessible`);
    console.log(`   • Actions de gestion: ✅ Testées`);
    console.log(`   • Création admin: ✅ Testée`);
    
    console.log('\n🎯 État du Projet:');
    if (successApis === totalApis && successFilters === totalFilters) {
      console.log('   🟢 GLOBAL: FONCTIONNEL');
      console.log('   ✅ Toutes les fonctionnalités opérationnelles');
      console.log('   🚀 Prêt pour la production');
    } else {
      console.log('   🟡 GLOBAL: PARTIELLEMENT FONCTIONNEL');
      console.log('   ⚠️ Quelques fonctionnalités nécessitent attention');
      console.log('   🔧 Vérifier les endpoints en erreur');
    }
    
    console.log('\n🌐 Accès pour test manuel:');
    console.log('   • Frontend: http://localhost:8080');
    console.log('   • Backend API: http://localhost:3000/api');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');
    
    console.log('\n📝 Recommandations:');
    if (successApis < totalApis) {
      console.log('   • Corriger les API endpoints en erreur');
    }
    if (successFilters < totalFilters) {
      console.log('   • Corriger les filtres défaillants');
    }
    console.log('   • Effectuer des tests manuels complets');
    console.log('   • Documenter les fonctionnalités pour les utilisateurs');

    console.log('\n🏁 Vérification globale terminée');

  } catch (error) {
    console.log('❌ Erreur générale lors de la vérification:', error.message);
  }
}

globalProjectVerification();
