const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Charger serviceAccountKey.json
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function listUsers() {
  console.log('👥 UTILISATEURS FINTRACE GREEN');
  console.log('================================');
  
  const usersSnapshot = await db.collection('users').get();
  console.log(`📊 Nombre d'utilisateurs: ${usersSnapshot.size}\n`);
  
  usersSnapshot.forEach((doc, index) => {
    const user = doc.data();
    console.log(`${index + 1}. 👤 Utilisateur: ${user.profile.firstName} ${user.profile.lastName}`);
    console.log(`   📧 Email: ${user.profile.email}`);
    console.log(`   📱 Téléphone: ${user.profile.phone}`);
    console.log(`   🎯 Segment: ${user.segmentation.segment} -> ${user.segmentation.subSegment}`);
    console.log(`   💎 Abonnement: ${user.subscription.plan} (${user.subscription.status})`);
    console.log(`   📊 Stats: ${user.stats.totalTransactions} transactions, ${user.stats.carbonFootprint}kg CO2, Score ESG: ${user.stats.esgScore}`);
    console.log(`   🌱 Préférences ESG: Tracking=${user.esgPreferences.enableCarbonTracking}, Objectif=${user.esgPreferences.carbonGoal}kg`);
    console.log(`   📅 Créé le: ${user.createdAt.toDate().toLocaleDateString('fr-FR')}`);
    console.log(`   🆔 ID: ${doc.id}`);
    console.log('');
  });
}

async function listAdmin() {
  console.log('🏢 CONFIGURATION ADMIN');
  console.log('====================');
  
  const adminSnapshot = await db.collection('admin').get();
  
  adminSnapshot.forEach((doc) => {
    const admin = doc.data();
    console.log(`⚙️ Configuration Système:`);
    console.log(`   🌐 Maintenance: ${admin.config.maintenance.enabled ? 'Activée' : 'Désactivée'}`);
    console.log(`   🚀 Features ESG: ${admin.config.features.esgAnalytics ? 'Activées' : 'Désactivées'}`);
    console.log(`   💰 Mobile Money: ${admin.config.features.mobileMoneySync ? 'Activé' : 'Désactivé'}`);
    console.log(`   📊 Analytics: ${admin.config.features.analytics ? 'Activés' : 'Désactivés'}`);
    console.log(`   💎 Prix Premium: ${admin.config.pricing.premium.monthly} FCFA/mois`);
    console.log(`   📈 Total Users: ${admin.stats.totalUsers}`);
    console.log(`   💸 Revenue Mensuel: ${admin.stats.revenue.monthly.toLocaleString()} FCFA`);
    console.log(`   🌱 Total Carbon Offset: ${admin.stats.totalCarbonOffset} kg`);
    console.log(`   📅 Dernière MAJ: ${admin.lastUpdated.toDate().toLocaleDateString('fr-FR')}`);
    console.log(`   👤 MAJ par: ${admin.updatedBy}`);
    console.log('');
  });
}

async function listTransactions() {
  console.log('💰 TRANSACTIONS RECENTES');
  console.log('=======================');
  
  const transactionsSnapshot = await db.collection('transactions').limit(5).get();
  console.log(`📊 Nombre de transactions: ${transactionsSnapshot.size}\n`);
  
  transactionsSnapshot.forEach((doc, index) => {
    const transaction = doc.data();
    console.log(`${index + 1}. 💵 Transaction: ${transaction.title}`);
    console.log(`   💰 Montant: ${transaction.amount.toLocaleString()} ${transaction.currency}`);
    console.log(`   📂 Catégorie: ${transaction.category} -> ${transaction.subcategory}`);
    console.log(`   📅 Date: ${transaction.date.toDate().toLocaleDateString('fr-FR')}`);
    console.log(`   🌱 Carbone: ${transaction.esg.carbonFootprint}kg, Score ESG: ${transaction.esg.esgScore}`);
    console.log(`   📱 Source: ${transaction.source.provider} (${transaction.source.type})`);
    console.log(`   🆔 ID: ${doc.id}`);
    console.log('');
  });
}

async function listESGScores() {
  console.log('🌱 SCORES ESG UTILISATEURS');
  console.log('==========================');
  
  const esgSnapshot = await db.collection('esg_scores').get();
  console.log(`📊 Nombre de scores ESG: ${esgSnapshot.size}\n`);
  
  esgSnapshot.forEach((doc, index) => {
    const esg = doc.data();
    console.log(`${index + 1}. 🌱 Score ESG - Période: ${esg.period}`);
    console.log(`   📊 Score Global: ${esg.scores.overall.score} (${esg.scores.overall.grade})`);
    console.log(`   🌍 Environnemental: ${esg.scores.environmental.score}`);
    console.log(`   👥 Social: ${esg.scores.social.score}`);
    console.log(`   🏛️ Gouvernance: ${esg.scores.governance.score}`);
    console.log(`   📈 Comparaisons: Utilisateur=${esg.comparisons.userAverage}, Segment=${esg.comparisons.segmentAverage}`);
    console.log(`   📅 Calculé le: ${esg.calculatedAt.toDate().toLocaleDateString('fr-FR')}`);
    console.log(`   🆔 ID: ${doc.id}`);
    console.log('');
  });
}

async function main() {
  try {
    await listUsers();
    await listAdmin();
    await listTransactions();
    await listESGScores();
    
    console.log('🌱 Données FinTrace Green chargées avec succès !');
    console.log('🔗 Firebase Console: https://console.firebase.google.com/project/fintracegreen-e803a/firestore/data');
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
  process.exit(0);
}

// Exécuter si appelé directement
if (require.main === module) {
  main();
}

module.exports = {
  listUsers,
  listAdmin,
  listTransactions,
  listESGScores,
  main
};
