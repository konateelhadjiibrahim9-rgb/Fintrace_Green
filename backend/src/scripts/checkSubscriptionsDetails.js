require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function checkSubscriptionsDetails() {
  try {
    console.log('🔍 Vérification détaillée des abonnements...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Récupérer les abonnements
    const subscriptionsSnapshot = await db.collection('subscriptions').get();
    const subscriptions = subscriptionsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    console.log('\n💳 ABONNEMENTS DÉTAILLÉS:');
    console.log('='.repeat(50));
    
    subscriptions.forEach(sub => {
      console.log(`\n💳 ABONNEMENT ID: ${sub.id}`);
      console.log(`  Utilisateur ID: ${sub.userId || 'N/A'}`);
      console.log(`  Plan: ${sub.plan || 'N/A'}`);
      console.log(`  Statut: ${sub.status || 'N/A'}`);
      console.log(`  Montant: ${sub.amount || 'N/A'}`);
      console.log(`  Début: ${sub.startDate || 'N/A'}`);
      console.log(`  Fin: ${sub.endDate || 'N/A'}`);
      console.log(`  Créé le: ${sub.createdAt || 'N/A'}`);
    });
    
    console.log('\n📊 STATISTIQUES:');
    console.log('='.repeat(50));
    console.log(`Total abonnements: ${subscriptions.length}`);
    
    const activeSubscriptions = subscriptions.filter(sub => sub.status === 'active');
    console.log(`Abonnements actifs: ${activeSubscriptions.length}`);
    
    const trialSubscriptions = subscriptions.filter(sub => sub.status === 'trial');
    console.log(`Abonnements en essai: ${trialSubscriptions.length}`);
    
    const cancelledSubscriptions = subscriptions.filter(sub => sub.status === 'cancelled');
    console.log(`Abonnements annulés: ${cancelledSubscriptions.length}`);
    
    // Vérifier les utilisateurs associés
    console.log('\n🔗 VÉRIFICATION UTILISATEURS ASSOCIÉS:');
    console.log('='.repeat(50));
    
    const usersSnapshot = await db.collection('users').get();
    const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    subscriptions.forEach(sub => {
      if (sub.userId) {
        const associatedUser = users.find(user => user.id === sub.userId);
        if (associatedUser) {
          console.log(`✅ Abonnement ${sub.id} → Utilisateur ${associatedUser.fullName || associatedUser.email}`);
        } else {
          console.log(`❌ Abonnement ${sub.id} → Utilisateur ${sub.userId} NON TROUVÉ`);
        }
      } else {
        console.log(`⚠️ Abonnement ${sub.id} → SANS utilisateur associé`);
      }
    });
    
    console.log('\n📋 VÉRIFICATION TERMINÉE');
    
  } catch (error) {
    console.error('❌ Erreur lors de la vérification:', error.message);
  }
}

checkSubscriptionsDetails();
