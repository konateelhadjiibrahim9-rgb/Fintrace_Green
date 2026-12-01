const axios = require('axios');

async function testTransactionsPage() {
  try {
    console.log('🔍 Test de la page Transactions...\n');

    // 1. Login admin pour obtenir le token
    console.log('1️⃣ Connexion admin...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer les données de la page transactions
    console.log('2️⃣ Récupération des données de la page transactions...');
    const transactionsResponse = await axios.get('http://localhost:3000/api/transactions', {
      headers: { 'Authorization': `Bearer ${token}` },
      params: { page: 1, limit: 50 }
    });
    
    const allTransactions = transactionsResponse.data.data.transactions || [];
    const pagination = transactionsResponse.data.data.pagination || {};
    
    console.log(`✅ Page transactions affiche: ${allTransactions.length} transactions\n`);

    // 3. Statistiques des transactions
    console.log('3️⃣ Statistiques des transactions:');
    
    let totalAmount = 0;
    let totalCarbon = 0;
    let typesCount = {};
    let categoriesCount = {};
    let statusCount = {};
    let userTransactions = {};
    
    allTransactions.forEach(tx => {
      totalAmount += tx.amount || 0;
      totalCarbon += tx.carbonFootprint || 0;
      
      typesCount[tx.type] = (typesCount[tx.type] || 0) + 1;
      categoriesCount[tx.category] = (categoriesCount[tx.category] || 0) + 1;
      statusCount[tx.status] = (statusCount[tx.status] || 0) + 1;
      
      if (!userTransactions[tx.uid]) {
        userTransactions[tx.uid] = 0;
      }
      userTransactions[tx.uid]++;
    });
    
    console.log(`   • Total transactions: ${allTransactions.length}`);
    console.log(`   • Montant total: ${totalAmount.toLocaleString('fr-FR')} XOF`);
    console.log(`   • Carbone total: ${totalCarbon.toFixed(1)} kg CO2`);
    console.log(`   • Montant moyen: ${Math.round(totalAmount / allTransactions.length).toLocaleString('fr-FR')} XOF`);
    console.log(`   • Pagination: page ${pagination.page || 1}/${pagination.totalPages || 1} (${pagination.total || allTransactions.length} total)`);
    
    console.log(`\n   • Par type: ${Object.entries(typesCount).map(([t, c]) => `${t} (${c})`).join(', ')}`);
    console.log(`   • Par catégorie: ${Object.entries(categoriesCount).map(([c, n]) => `${c} (${n})`).join(', ')}`);
    console.log(`   • Par statut: ${Object.entries(statusCount).map(([s, n]) => `${s} (${n})`).join(', ')}`);
    
    console.log(`\n   • Transactions par utilisateur:`);
    const userNames = {
      'test_user_001': 'Test User',
      'test_user_004': 'Marie Konan',
      'test_user_005': 'Yao Bamba',
      'test_user_006': 'Aminata Touré',
      'test_user_007': 'Kouadio Kouamé',
      'test_user_008': 'Fatoumata Diallo',
      'test_user_009': 'Mohamed Sylla',
      'test_user_010': 'Adama Konaté',
      'test_user_011': 'Brahima Ouattara',
      'test_user_012': 'Awa Bamba',
      'test_user_013': 'Sékou Doumbia',
      'O9jLILSpfStKftlbR94O': 'Jean Kouame'
    };
    
    for (const [uid, count] of Object.entries(userTransactions)) {
      const userName = userNames[uid] || uid;
      console.log(`     - ${userName}: ${count} transactions`);
    }

    // 4. Vérification que les transactions sont bien affichées
    console.log('\n4️⃣ Vérification de l\'affichage:');
    const expectedTransactions = 39; // Nombre de transactions créées
    const isCorrect = allTransactions.length >= expectedTransactions;
    
    console.log(`   Transactions attendues: ${expectedTransactions}`);
    console.log(`   Transactions affichées: ${allTransactions.length}`);
    console.log(`   Affichage correct: ${isCorrect ? '✅' : '❌'}`);
    
    if (isCorrect) {
      console.log('\n🎉 Page Transactions fonctionne parfaitement !');
      console.log('\n📊 Résumé:');
      console.log(`   • Page transactions: ${allTransactions.length} transactions affichées`);
      console.log(`   • Volume total: ${totalAmount.toLocaleString('fr-FR')} XOF`);
      console.log(`   • Impact carbone: ${totalCarbon.toFixed(1)} kg CO2`);
      console.log(`   • Types variés: ${Object.keys(typesCount).length} types`);
      console.log(`   • Catégories variées: ${Object.keys(categoriesCount).length} catégories`);
    } else {
      console.log('\n❌ Erreur dans l\'affichage des transactions !');
    }

    // 5. Afficher les 5 dernières transactions
    console.log('\n5️⃣ 5 dernières transactions:');
    const sortedTransactions = allTransactions
      .sort((a, b) => new Date(b.date) - new Date(a.date))
      .slice(0, 5);
    
    sortedTransactions.forEach((tx, index) => {
      const userName = userNames[tx.uid] || tx.uid;
      const date = new Date(tx.date).toLocaleDateString('fr-FR');
      console.log(`   ${index + 1}. ${userName} - ${tx.amount.toLocaleString('fr-FR')} XOF - ${tx.category} - ${date}`);
    });

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testTransactionsPage();
