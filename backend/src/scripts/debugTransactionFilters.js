const axios = require('axios');

async function debugTransactionFilters() {
  try {
    console.log('🔍 DEBUG DES FILTRES TRANSACTIONS\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Analyse des transactions brutes
    console.log('2️⃣ Analyse des transactions brutes...');
    
    const txResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const allTx = txResponse.data.data.transactions || [];
    console.log(`📊 Total transactions: ${allTx.length}`);
    
    if (allTx.length > 0) {
      console.log('\n📋 Structure des transactions:');
      allTx.slice(0, 3).forEach((tx, index) => {
        console.log(`   ${index + 1}. Transaction ${tx.id || tx.uid}:`);
        console.log(`      • Type: "${tx.type}"`);
        console.log(`      • Catégorie: "${tx.category}"`);
        console.log(`      • Montant: ${tx.amount}`);
        console.log(`      • Date: ${tx.date}`);
        console.log(`      • Description: "${tx.description || 'N/A'}"`);
        console.log(`      • UserID: ${tx.userId || tx.uid || 'N/A'}`);
      });
      
      // Analyser les valeurs uniques
      console.log('\n🔍 Valeurs uniques:');
      const types = [...new Set(allTx.map(tx => tx.type).filter(Boolean))];
      const categories = [...new Set(allTx.map(tx => tx.category).filter(Boolean))];
      const amounts = [...new Set(allTx.map(tx => tx.amount).filter(Boolean))];
      
      console.log(`   • Types uniques: ${types.join(', ')}`);
      console.log(`   • Catégories uniques: ${categories.join(', ')}`);
      console.log(`   • Montants uniques: ${amounts.slice(0, 5).join(', ')}${amounts.length > 5 ? '...' : ''}`);
      
    } else {
      console.log('❌ Aucune transaction trouvée');
      return;
    }

    // 3. Test des filtres avec les bonnes valeurs
    console.log('\n3️⃣ Test des filtres avec valeurs réelles...');
    
    if (allTx.length > 0) {
      const firstTx = allTx[0];
      const realType = firstTx.type;
      const realCategory = firstTx.category;
      
      console.log(`   • Test avec type réel: "${realType}"`);
      try {
        const typeTest = await axios.get('http://localhost:3000/api/transactions', {
          headers: { 'Authorization': `Bearer ${token}` },
          params: { type: realType }
        });
        const results = typeTest.data.data.transactions || [];
        console.log(`     → Résultats: ${results.length} transactions`);
      } catch (error) {
        console.log(`     → Erreur: ${error.message}`);
      }
      
      console.log(`   • Test avec catégorie réelle: "${realCategory}"`);
      try {
        const catTest = await axios.get('http://localhost:3000/api/transactions', {
          headers: { 'Authorization': `Bearer ${token}` },
          params: { category: realCategory }
        });
        const results = catTest.data.data.transactions || [];
        console.log(`     → Résultats: ${results.length} transactions`);
      } catch (error) {
        console.log(`     → Erreur: ${error.message}`);
      }
    }

    // 4. Vérification du backend
    console.log('\n4️⃣ Vérification du service de transactions...');
    
    // Vérifier le service backend
    try {
      const { getDb } = require('../config/firebase');
      const db = getDb();
      
      // Vérifier la collection transactions
      const usersSnapshot = await db.collection('users').limit(5).get();
      console.log(`📊 Collection users: ${usersSnapshot.size} documents`);
      
      // Vérifier les sous-collections transactions
      let totalTxInSubcollections = 0;
      for (const userDoc of usersSnapshot.docs) {
        const txSnapshot = await userDoc.ref.collection('transactions').get();
        totalTxInSubcollections += txSnapshot.size;
        
        if (txSnapshot.size > 0) {
          const firstTx = txSnapshot.docs[0].data();
          console.log(`   • User ${userDoc.id}: ${txSnapshot.size} transactions`);
          console.log(`     → Premier type: "${firstTx.type}"`);
          console.log(`     → Première catégorie: "${firstTx.category}"`);
        }
      }
      
      console.log(`📊 Total transactions dans sous-collections: ${totalTxInSubcollections}`);
      
    } catch (firestoreError) {
      console.log('❌ Erreur Firestore:', firestoreError.message);
    }

    // 5. Diagnostic
    console.log('\n5️⃣ Diagnostic des problèmes:');
    
    if (allTx.length > 0) {
      console.log('✅ Transactions trouvées dans l\'API');
      console.log('❌ Les filtres ne fonctionnent pas correctement');
      console.log('\n   Causes possibles:');
      console.log('   • Le service de filtrage utilise des noms de champs incorrects');
      console.log('   • La logique de filtrage est défectueuse');
      console.log('   • Les paramètres de filtrage ne sont pas correctement transmis');
    } else {
      console.log('❌ Aucune transaction trouvée');
      console.log('\n   Causes possibles:');
      console.log('   • Les transactions sont stockées dans les sous-collections users');
      console.log('   • L\'API ne lit pas les bonnes données');
      console.log('   • Les données de test n\'existent pas');
    }

    console.log('\n🎯 Recommandations:');
    console.log('   • Corriger le service de filtrage des transactions');
    console.log('   • Vérifier les noms de champs utilisés dans les filtres');
    console.log('   • Ajouter des logs de debug dans le service');
    console.log('   • Tester avec les valeurs réelles des transactions');

    console.log('\n🏁 Debug terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

debugTransactionFilters();
