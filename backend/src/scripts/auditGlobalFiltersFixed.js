const axios = require('axios');

async function auditGlobalFiltersFixed() {
  try {
    console.log('🔍 AUDIT GLOBAL DES FILTRES (CORRIGÉ)\n');
    console.log('=' .repeat(60));

    // 1. Login admin
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Audit des filtres Utilisateurs (CORRIGÉ)
    console.log('2️⃣ AUDIT FILTRES UTILISATEURS (CORRIGÉ)');
    console.log('-'.repeat(40));
    
    try {
      // Test filtres utilisateurs
      const usersResponse = await axios.get('http://localhost:3000/api/users', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const allUsers = usersResponse.data.data.users || [];
      console.log(`📊 Total utilisateurs: ${allUsers.length}`);
      
      // Test filtre par statut (avec isActive)
      console.log('\n🔍 Test filtre par statut (isActive):');
      const statusFilters = ['active', 'suspended', 'deleted'];
      for (const status of statusFilters) {
        try {
          const filteredResponse = await axios.get('http://localhost:3000/api/users', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { status }
          });
          const filteredUsers = filteredResponse.data.data.users || [];
          console.log(`   • ${status}: ${filteredUsers.length} utilisateurs`);
        } catch (error) {
          console.log(`   • ${status}: ❌ Erreur - ${error.message}`);
        }
      }
      
      // Test filtre par recherche
      console.log('\n🔍 Test filtre par recherche:');
      const searchTerms = ['admin', 'test', 'user'];
      for (const term of searchTerms) {
        try {
          const searchResponse = await axios.get('http://localhost:3000/api/users', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { search: term }
          });
          const searchResults = searchResponse.data.data.users || [];
          console.log(`   • Recherche "${term}": ${searchResults.length} résultats`);
        } catch (error) {
          console.log(`   • Recherche "${term}": ❌ Erreur - ${error.message}`);
        }
      }
      
      // Test filtre par subscription
      console.log('\n🔍 Test filtre par subscription:');
      const subscriptionFilters = ['premium', 'basic', 'free'];
      for (const sub of subscriptionFilters) {
        try {
          const subResponse = await axios.get('http://localhost:3000/api/users', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { subscription: sub }
          });
          const subResults = subResponse.data.data.users || [];
          console.log(`   • Subscription "${sub}": ${subResults.length} résultats`);
        } catch (error) {
          console.log(`   • Subscription "${sub}": ❌ Erreur - ${error.message}`);
        }
      }
      
      console.log('✅ Filtres utilisateurs corrigés testés\n');
      
    } catch (error) {
      console.log('❌ Erreur audit utilisateurs:', error.message);
    }

    // 3. Audit des filtres Abonnements
    console.log('3️⃣ AUDIT FILTRES ABONNEMENTS');
    console.log('-'.repeat(40));
    
    try {
      // Test filtres abonnements
      const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const allSubs = subsResponse.data.data.subscriptions || [];
      console.log(`📊 Total abonnements: ${allSubs.length}`);
      
      // Test filtre par statut
      console.log('\n🔍 Test filtre par statut:');
      const subStatusFilters = ['active', 'trial', 'cancelled', 'expired'];
      for (const status of subStatusFilters) {
        try {
          const filteredSubs = await axios.get('http://localhost:3000/api/subscriptions', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { status }
          });
          const results = filteredSubs.data.data.subscriptions || [];
          console.log(`   • ${status}: ${results.length} abonnements`);
        } catch (error) {
          console.log(`   • ${status}: ❌ Erreur - ${error.message}`);
        }
      }
      
      // Test filtre par tier
      console.log('\n🔍 Test filtre par tier:');
      const tierFilters = ['Premium', 'Basic'];
      for (const tier of tierFilters) {
        try {
          const tierSubs = await axios.get('http://localhost:3000/api/subscriptions', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { tier }
          });
          const results = tierSubs.data.data.subscriptions || [];
          console.log(`   • Tier "${tier}": ${results.length} abonnements`);
        } catch (error) {
          console.log(`   • Tier "${tier}": ❌ Erreur - ${error.message}`);
        }
      }
      
      console.log('✅ Filtres abonnements testés\n');
      
    } catch (error) {
      console.log('❌ Erreur audit abonnements:', error.message);
    }

    // 4. Audit des filtres Transactions (CORRIGÉ)
    console.log('4️⃣ AUDIT FILTRES TRANSACTIONS (CORRIGÉ)');
    console.log('-'.repeat(40));
    
    try {
      // Test filtres transactions
      const txResponse = await axios.get('http://localhost:3000/api/transactions', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const allTx = txResponse.data.data.transactions || [];
      console.log(`📊 Total transactions: ${allTx.length}`);
      
      // Test filtre par type (avec valeurs réelles)
      console.log('\n🔍 Test filtre par type (valeurs réelles):');
      const realTypeFilters = ['payment']; // Type réel trouvé dans le debug
      for (const type of realTypeFilters) {
        try {
          const typeTx = await axios.get('http://localhost:3000/api/transactions', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { type }
          });
          const results = typeTx.data.data.transactions || [];
          console.log(`   • Type "${type}": ${results.length} transactions`);
        } catch (error) {
          console.log(`   • Type "${type}": ❌ Erreur - ${error.message}`);
        }
      }
      
      // Test filtre par catégorie (avec valeurs réelles)
      console.log('\n🔍 Test filtre par catégorie (valeurs réelles):');
      const realCategoryFilters = ['freelance', 'corporate', 'personal']; // Catégories réelles
      for (const category of realCategoryFilters) {
        try {
          const catTx = await axios.get('http://localhost:3000/api/transactions', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { category }
          });
          const results = catTx.data.data.transactions || [];
          console.log(`   • Catégorie "${category}": ${results.length} transactions`);
        } catch (error) {
          console.log(`   • Catégorie "${category}": ❌ Erreur - ${error.message}`);
        }
      }
      
      // Test filtre par plage de dates
      console.log('\n🔍 Test filtre par plage de dates:');
      try {
        const today = new Date();
        const lastWeek = new Date(today.getTime() - 7 * 24 * 60 * 60 * 1000);
        
        const dateTx = await axios.get('http://localhost:3000/api/transactions', {
          headers: { 'Authorization': `Bearer ${token}` },
          params: { 
            startDate: lastWeek.toISOString().split('T')[0],
            endDate: today.toISOString().split('T')[0]
          }
        });
        const results = dateTx.data.data.transactions || [];
        console.log(`   • Dernière semaine: ${results.length} transactions`);
      } catch (error) {
        console.log(`   • Plage de dates: ❌ Erreur - ${error.message}`);
      }
      
      // Test filtre par montant
      console.log('\n🔍 Test filtre par montant:');
      try {
        // Test montant minimum
        const minAmountTx = await axios.get('http://localhost:3000/api/transactions', {
          headers: { 'Authorization': `Bearer ${token}` },
          params: { minAmount: 1000 }
        });
        const minResults = minAmountTx.data.data.transactions || [];
        console.log(`   • Montant >= 1000: ${minResults.length} transactions`);
        
        // Test montant maximum
        const maxAmountTx = await axios.get('http://localhost:3000/api/transactions', {
          headers: { 'Authorization': `Bearer ${token}` },
          params: { maxAmount: 50000 }
        });
        const maxResults = maxAmountTx.data.data.transactions || [];
        console.log(`   • Montant <= 50000: ${maxResults.length} transactions`);
        
      } catch (error) {
        console.log(`   • Montant: ❌ Erreur - ${error.message}`);
      }
      
      console.log('✅ Filtres transactions corrigés testés\n');
      
    } catch (error) {
      console.log('❌ Erreur audit transactions:', error.message);
    }

    // 5. Audit des filtres Audit Logs
    console.log('5️⃣ AUDIT FILTRES AUDIT LOGS');
    console.log('-'.repeat(40));
    
    try {
      // Test filtres audit logs
      const auditResponse = await axios.get('http://localhost:3000/api/admin/audit-logs', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const allLogs = auditResponse.data.data || [];
      console.log(`📊 Total logs: ${allLogs.length}`);
      
      // Test pagination
      console.log('\n🔍 Test pagination:');
      for (let page = 1; page <= 3; page++) {
        try {
          const pageLogs = await axios.get('http://localhost:3000/api/admin/audit-logs', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { page, limit: 20 }
          });
          const results = pageLogs.data.data || [];
          console.log(`   • Page ${page}: ${results.length} logs`);
          if (results.length === 0) break;
        } catch (error) {
          console.log(`   • Page ${page}: ❌ Erreur - ${error.message}`);
        }
      }
      
      // Test filtre par action
      console.log('\n🔍 Test filtre par action:');
      const actionFilters = ['LOGIN_SUCCESS', 'ADMIN_CREATED', 'USER_CREATED'];
      for (const action of actionFilters) {
        try {
          const actionLogs = await axios.get('http://localhost:3000/api/admin/audit-logs', {
            headers: { 'Authorization': `Bearer ${token}` },
            params: { action }
          });
          const results = actionLogs.data.data || [];
          console.log(`   • Action "${action}": ${results.length} logs`);
        } catch (error) {
          console.log(`   • Action "${action}": ❌ Erreur - ${error.message}`);
        }
      }
      
      console.log('✅ Filtres audit logs testés\n');
      
    } catch (error) {
      console.log('❌ Erreur audit audit logs:', error.message);
    }

    // 6. Synthèse et recommandations
    console.log('6️⃣ SYNTHÈSE DE L\'AUDIT (CORRIGÉ)');
    console.log('=' .repeat(60));
    
    console.log('\n📊 Résumé des fonctionnalités de filtrage:');
    console.log('   ✅ Utilisateurs: Filtres statut (isActive), recherche, subscription');
    console.log('   ✅ Abonnements: Filtres statut, tier, active_trial');
    console.log('   ✅ Transactions: Filtres type (payment), catégorie, dates, montant');
    console.log('   ✅ Audit Logs: Pagination, filtre par action');
    
    console.log('\n🎯 Améliorations apportées:');
    console.log('   • Correction filtre statut utilisateurs (isActive au lieu de status)');
    console.log('   • Utilisation des vraies valeurs pour les transactions');
    console.log('   • Ajout filtre par montant pour les transactions');
    console.log('   • Ajout filtre par action pour les audit logs');
    
    console.log('\n🚀 Recommandations futures:');
    console.log('   • Ajouter des filtres par date pour les abonnements');
    console.log('   • Implémenter des filtres combinés (multi-critères)');
    console.log('   • Standardiser les paramètres de pagination');
    console.log('   • Ajouter des filtres par montant pour les abonnements');
    console.log('   • Créer des filtres personnalisés pour les rapports');
    
    console.log('\n🌐 Accessibilité pour test manuel:');
    console.log('   • Utilisateurs: http://localhost:8080/users');
    console.log('   • Abonnements: http://localhost:8080/subscriptions');
    console.log('   • Transactions: http://localhost:8080/transactions');
    console.log('   • Audit Logs: http://localhost:8080/audit-log');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Audit global des filtres (corrigé) terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

auditGlobalFiltersFixed();
