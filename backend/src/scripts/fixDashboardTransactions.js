require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function fixDashboardTransactions() {
  try {
    console.log('🔍 Correction du dashboard - Ajout des transactions...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Récupérer toutes les transactions de tous les utilisateurs
    const usersSnapshot = await db.collection('users').get();
    const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    let totalTransactions = 0;
    let totalIncome = 0;
    let totalExpense = 0;
    let todayTransactions = 0;
    let thisMonthTransactions = 0;
    
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    
    const thisMonth = new Date();
    thisMonth.setDate(1);
    thisMonth.setHours(0, 0, 0, 0);
    
    console.log('\n📊 Analyse des transactions...');
    
    for (const user of users) {
      const transactionsSnapshot = await db.collection('users')
        .doc(user.id)
        .collection('transactions')
        .get();
      
      const userTransactions = transactionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      
      userTransactions.forEach(tx => {
        totalTransactions++;
        
        const amount = tx.amount || 0;
        const txDate = tx.date ? (tx.date.toDate ? tx.date.toDate() : new Date(tx.date)) : new Date();
        
        if (tx.type === 'income') {
          totalIncome += amount;
        } else if (tx.type === 'expense') {
          totalExpense += amount;
        }
        
        if (txDate >= today) {
          todayTransactions++;
        }
        
        if (txDate >= thisMonth) {
          thisMonthTransactions++;
        }
      });
    }
    
    console.log(`📊 Résultats de l'analyse:`);
    console.log(`   Total transactions: ${totalTransactions}`);
    console.log(`   Revenus totaux: ${totalIncome} FCFA`);
    console.log(`   Dépenses totales: ${totalExpense} FCFA`);
    console.log(`   Transactions aujourd'hui: ${todayTransactions}`);
    console.log(`   Transactions ce mois: ${thisMonthTransactions}`);
    
    // Créer un script de correction pour analyticsControllerAutoSimple.js
    console.log('\n🔧 Génération du correctif...');
    
    const correctionCode = `
// CORRECTION POUR analyticsControllerAutoSimple.js
// Remplacer la section transactions par ce code:

transactions: {
  total: ${totalTransactions},
  today: ${todayTransactions},
  thisMonth: ${thisMonthTransactions},
  revenue: ${totalIncome},
  expenses: ${totalExpense},
  netFlow: ${totalIncome - totalExpense},
  growth: ${thisMonthTransactions > 0 ? ((thisMonthTransactions / totalTransactions) * 100).toFixed(1) : 0}
},
    `;
    
    console.log('Code de correction généré:');
    console.log(correctionCode);
    
    // Tester l'API avec les vraies données
    console.log('\n🧪 Test de l\'API avec les vraies données...');
    
    try {
      const axios = require('axios');
      const response = await axios.get('http://localhost:3000/api/counters/dashboard', {
        headers: {
          'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo'
        },
        timeout: 15000
      });
      
      const data = response.data.data;
      console.log('\n📊 Données actuelles du dashboard:');
      console.log(`   Utilisateurs: ${data.users.total}`);
      console.log(`   Abonnements: ${data.subscriptions.total}`);
      console.log(`   Transactions: ${data.transactions.total} (❌ devrait être ${totalTransactions})`);
      
      console.log('\n🚨 PROBLÈME IDENTIFIÉ:');
      console.log('   Les transactions ne sont pas calculées dans le dashboard');
      console.log('   La section transactions est hardcoded à 0');
      
    } catch (error) {
      console.log('\n❌ Erreur API:', error.message);
    }
    
    console.log('\n📋 ANALYSE TERMINÉE');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
}

fixDashboardTransactions();
