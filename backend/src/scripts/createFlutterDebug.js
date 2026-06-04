require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function createFlutterDebug() {
  try {
    console.log('🔍 Création de données de test pour Flutter...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Vérifier l'utilisateur de test
    const userId = "JAxczXl6tSOT7jKXdNvvY7tXPDp1";
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.log('❌ Utilisateur de test non trouvé');
      return;
    }
    
    console.log('✅ Utilisateur trouvé:', userDoc.data().fullName || userDoc.data().email);
    
    // Créer des transactions de test visibles dans Flutter
    const testTransactions = [
      {
        accountId: "flutter_test_account",
        title: "Salaire Mensuel",
        description: "Salaire de mars 2026",
        amount: 500000,
        type: "income",
        category: "Salaire",
        source: "Employeur",
        date: new Date('2026-03-15'),
      },
      {
        accountId: "flutter_test_account",
        title: "Loyer Appartement",
        description: "Loyer mensuel",
        amount: 150000,
        type: "expense",
        category: "Logement",
        source: "Propriétaire",
        date: new Date('2026-03-10'),
      },
      {
        accountId: "flutter_test_account",
        title: "Courses Alimentaires",
        description: "Courses hebdomadaires",
        amount: 75000,
        type: "expense",
        category: "Alimentation",
        source: "Supermarché",
        date: new Date('2026-03-20'),
      },
      {
        accountId: "flutter_test_account",
        title: "Freelance Projet",
        description: "Projet web development",
        amount: 200000,
        type: "income",
        category: "Freelance",
        source: "Client Web",
        date: new Date('2026-03-18'),
      },
      {
        accountId: "flutter_test_account",
        title: "Transport Transport",
        description: "Transport urbain",
        amount: 25000,
        type: "expense",
        category: "Transport",
        source: "Bus/Taxi",
        date: new Date('2026-03-19'),
      }
    ];
    
    console.log('\n📝 Création des transactions de test...');
    
    for (const txData of testTransactions) {
      const transactionRef = db.collection('users').doc(userId).collection('transactions').doc();
      
      const transactionData = {
        ...txData,
        id: transactionRef.id,
        userId: userId,
        createdAt: new Date(),
        updatedAt: new Date(),
      };
      
      await transactionRef.set(transactionData);
      console.log(`✅ Transaction créée: ${txData.title} (${txData.type}) - ${txData.amount} FCFA`);
    }
    
    // Vérifier les transactions créées
    const transactionsSnapshot = await db.collection('users')
      .doc(userId)
      .collection('transactions')
      .get();
    
    const transactions = transactionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    console.log('\n📊 RÉCAPITULATIF FINAL:');
    console.log(`   Total transactions: ${transactions.length}`);
    
    const income = transactions.filter(t => t.type === 'income');
    const expense = transactions.filter(t => t.type === 'expense');
    
    console.log(`   Revenus: ${income.length} (${income.reduce((sum, t) => sum + t.amount, 0)} FCFA)`);
    console.log(`   Dépenses: ${expense.length} (${expense.reduce((sum, t) => sum + t.amount, 0)} FCFA)`);
    
    const balance = income.reduce((sum, t) => sum + t.amount, 0) - expense.reduce((sum, t) => sum + t.amount, 0);
    console.log(`   Solde: ${balance} FCFA`);
    
    // Afficher les catégories pour vérification
    console.log('\n📂 CATÉGORIES:');
    const categories = [...new Set(transactions.map(t => t.category))];
    categories.forEach(cat => {
      const catTransactions = transactions.filter(t => t.category === cat);
      const total = catTransactions.reduce((sum, t) => sum + t.amount, 0);
      console.log(`   ${cat}: ${catTransactions.length} transactions (${total} FCFA)`);
    });
    
    console.log('\n🎯 INSTRUCTIONS POUR FLUTTER:');
    console.log('='.repeat(50));
    console.log('1. Redémarrez l\'application Flutter');
    console.log('2. Allez sur la page d\'accueil (HomeScreen)');
    console.log('3. Vérifiez que le solde s\'affiche');
    console.log('4. Allez sur la page Analytics');
    console.log('5. Vérifiez les graphiques et statistiques');
    console.log('6. Si toujours vide, vérifiez les logs Flutter');
    
    console.log('\n📋 TEST TERMINÉ');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
}

createFlutterDebug();
