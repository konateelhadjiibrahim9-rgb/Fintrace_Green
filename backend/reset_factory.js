/**
 * Script de Reset Factory - Nettoyage Complet des Données
 * 
 * Ce script nettoie l'intégralité des données de test dans Firebase Firestore
 * pour repartir sur un environnement vierge.
 * 
 * Usage: node backend/reset_factory.js
 */

const admin = require('firebase-admin');

// Initialiser Firebase Admin SDK avec variables d'environnement
// Utiliser GOOGLE_APPLICATION_CREDENTIALS si disponible
let serviceAccount;

try {
  serviceAccount = require('./firebase-service-account.json');
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: 'fintracegreen-e803a'
  });
} catch (error) {
  // Si le fichier n'existe pas, utiliser les variables d'environnement
  console.log('⚠️  Fichier firebase-service-account.json non trouvé');
  console.log('📋 Instructions pour le nettoyage manuel Firebase:');
  console.log('1. Allez dans Firebase Console: https://console.firebase.google.com/project/fintracegreen-e803a/firestore/data');
  console.log('2. Sélectionnez chaque collection et supprimez tous les documents');
  console.log('3. Allez dans Firebase Console > Authentication > Users');
  console.log('4. Supprimez tous les comptes utilisateurs de test');
  console.log('\n🚪 Script terminé (nettoyage manuel requis)');
  process.exit(0);
}

const db = admin.firestore();

// Collections à nettoyer
const COLLECTIONS_TO_CLEAN = [
  'users',
  'transactions',
  'accounts',
  'budgets',
  'invoices',
  'savings_goals',
  'recurring_transactions',
  'bills',
  'utilities',
  'mobileMoneyAccounts',
  'mobileMoneyTransactions',
  'subscriptions',
  'paymentMethods',
  'paymentTransactions',
  'cinetpay_transactions',
  'referral_codes',
  'referrals',
  'pending_payments',
  'archived_payments',
  'aiInsights',
  'financialPredictions',
  'activity_logs'
];

/**
 * Supprime tous les documents d'une collection
 * @param {string} collectionName - Nom de la collection
 * @returns {Promise<number>} Nombre de documents supprimés
 */
async function deleteCollection(collectionName) {
  try {
    console.log(`🧹 Nettoyage de la collection: ${collectionName}`);
    
    const snapshot = await db.collection(collectionName).get();
    const batchSize = snapshot.size;
    
    if (batchSize === 0) {
      console.log(`✅ ${collectionName}: déjà vide (0 documents)`);
      return 0;
    }
    
    // Supprimer en batch (max 500 opérations par batch)
    const batch = db.batch();
    let deletedCount = 0;
    
    snapshot.docs.forEach((doc) => {
      batch.delete(doc.ref);
      deletedCount++;
    });
    
    await batch.commit();
    console.log(`✅ ${collectionName}: ${deletedCount} documents supprimés`);
    
    return deletedCount;
  } catch (error) {
    console.error(`❌ Erreur lors du nettoyage de ${collectionName}:`, error);
    throw error;
  }
}

/**
 * Supprime tous les comptes utilisateurs Firebase Auth
 * @returns {Promise<number>} Nombre de comptes supprimés
 */
async function deleteTestUsers() {
  try {
    console.log('🧹 Nettoyage des comptes utilisateurs Firebase Auth...');
    
    const listUsersResult = await admin.auth().listUsers();
    const users = listUsersResult.users;
    
    if (users.length === 0) {
      console.log('✅ Firebase Auth: déjà vide (0 comptes)');
      return 0;
    }
    
    // Supprimer tous les utilisateurs
    const deletePromises = users.map(user => admin.auth().deleteUser(user.uid));
    await Promise.all(deletePromises);
    
    console.log(`✅ Firebase Auth: ${users.length} comptes supprimés`);
    
    return users.length;
  } catch (error) {
    console.error('❌ Erreur lors du nettoyage Firebase Auth:', error);
    throw error;
  }
}

/**
 * Fonction principale de nettoyage
 */
async function resetFactory() {
  console.log('🚀 Démarrage du Reset Factory...\n');
  
  let totalDeleted = 0;
  const results = {};
  
  try {
    // Nettoyer toutes les collections Firestore
    for (const collectionName of COLLECTIONS_TO_CLEAN) {
      const deletedCount = await deleteCollection(collectionName);
      results[collectionName] = deletedCount;
      totalDeleted += deletedCount;
    }
    
    // Nettoyer Firebase Auth
    const authDeletedCount = await deleteTestUsers();
    results['firebase_auth'] = authDeletedCount;
    totalDeleted += authDeletedCount;
    
    console.log('\n📊 Résumé du nettoyage:');
    console.log('================================');
    
    for (const [collection, count] of Object.entries(results)) {
      console.log(`${collection}: ${count} documents/comptes supprimés`);
    }
    
    console.log('================================');
    console.log(`✅ TOTAL: ${totalDeleted} documents/comptes supprimés`);
    console.log('\n🎉 Reset Factory terminé avec succès!');
    
    return results;
  } catch (error) {
    console.error('\n❌ Erreur lors du Reset Factory:', error);
    process.exit(1);
  }
}

// Exécuter le reset factory
resetFactory()
  .then(() => {
    console.log('\n✅ Script terminé avec succès');
    process.exit(0);
  })
  .catch((error) => {
    console.error('\n❌ Script terminé avec erreur:', error);
    process.exit(1);
  });
